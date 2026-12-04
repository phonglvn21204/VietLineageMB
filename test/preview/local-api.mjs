import { randomUUID } from 'node:crypto';
import { createServer } from 'node:http';
import { readFile } from 'node:fs/promises';

const host = '127.0.0.1';
const port = process.argv.includes('--isolated-check') ? 18084 : 18080;
const password = 'VietLineageLocal2026!';
const account = {
  id: 1, email: 'owner@example.test', fullName: 'Nguyễn Văn Minh',
  emailVerified: true, phoneVerified: false,
};
const member = { ...account, id: 2, email: 'member@example.test', fullName: 'Nguyễn Thị An' };
const album = { id: 1, clanId: 1, name: 'Di sản dòng họ', description: 'Tư liệu mẫu', assetCount: 1 };
const previewImage = 'http://127.0.0.1:' + port + '/preview/temple.jpg';
const reports = [];
const uploaded = new Map();
const albumMedia = [
  { id: 1, albumId: 1, mediaType: 'IMAGE', viewUrl: previewImage, caption: 'Nhà thờ họ' },
];
const clan = { id: 1, name: 'Họ Nguyễn (dữ liệu mẫu)', description: 'Dòng họ dùng thử trên máy này.' };
const tree = { id: 1, clanId: clan.id, name: 'Gia phả họ Nguyễn', description: 'Cây gia phả mẫu' };
const place = { id: 1, clanId: clan.id, name: 'Nhà thờ họ Nguyễn', visibility: 'MEMBERS_ONLY', address: 'Nam Định' };
const day = new Intl.DateTimeFormat('sv-SE', {
  timeZone: 'Asia/Ho_Chi_Minh', year: 'numeric', month: '2-digit', day: '2-digit',
}).format(new Date());
const baseline = { clanId: clan.id, version: 0, timeZone: 'Asia/Ho_Chi_Minh' };
const events = new Map([[1, {
  ...baseline, id: 1, name: 'Họp mặt dòng họ', type: 'CLAN_MEETING', status: 'PUBLISHED',
  startTime: `${day}T09:00:00`, endTime: `${day}T11:00:00`,
  description: 'Sự kiện mẫu để thử lịch và màn hình chi tiết.',
  locationId: place.id, responsibleUserId: account.id, responsibleName: account.fullName,
}]]);
let nextEvent = 2;
const sessions = new Map();

function issue(user) {
  const pair = { accessToken: randomUUID(), refreshToken: randomUUID() };
  sessions.set(pair.refreshToken, { accessToken: pair.accessToken, user });
  return pair;
}

function respond(res, status, data, errorCode) {
  res.writeHead(status, { 'Content-Type': 'application/json; charset=utf-8', 'Cache-Control': 'no-store' });
  res.end(status === 204 ? undefined : JSON.stringify({ status, data, errorCode }));
}

async function readBody(req) {
  let text = '';
  for await (const chunk of req) {
    text += chunk;
    if (text.length > 16000) throw new Error('Request too large');
  }
  return text ? JSON.parse(text) : {};
}

function page(items, query) {
  const number = Number(query.get('page') ?? '0');
  const size = Number(query.get('size') ?? '20');
  if (!Number.isSafeInteger(number) || number < 0 || !Number.isSafeInteger(size) || size < 1 || size > 100) {
    throw new Error('Invalid pagination');
  }
  const offset = number * size;
  return { content: items.slice(offset, offset + size), last: offset + size >= items.length };
}

function eventFields(input) {
  const { name, type, description, startTime, endTime, locationId, responsibleUserId } = input;
  if (typeof name !== 'string' || !name.trim() || name.length > 255 ||
      !['OTHER', 'CLAN_MEETING', 'CLAN_ACTIVITY'].includes(type) ||
      (locationId != null && locationId !== place.id) ||
      (responsibleUserId != null && responsibleUserId !== account.id)) {
    throw new Error('Invalid preview event');
  }
  const dateTime = /^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}(:\d{2})?$/;
  if ([startTime, endTime].some((value) => value != null && !dateTime.test(value)) ||
      (startTime && endTime && endTime < startTime)) throw new Error('Invalid event time');
  return {
    name: name.trim(), type, description, startTime, endTime, locationId, responsibleUserId,
    responsibleName: responsibleUserId === account.id ? account.fullName : null,
  };
}

const server = createServer(async (req, res) => {
  const { pathname, searchParams: query } = new URL(req.url, `http://${host}:${port}`);
  const route = `${req.method} ${pathname}`;
  const ok = (data) => respond(res, 200, data);
  const listing = (items) => ok(page(items, query));
  try {
    const objectId = /^\/preview\/upload\/([a-f0-9-]+)$/.exec(pathname)?.[1];
    if (objectId) {
      const object = uploaded.get(objectId);
      if (!object) return respond(res, 404, null);
      if (req.method === 'PUT' && query.get('signature') === object.signature &&
          object.expiresAt > Date.now() && !object.bytes &&
          !req.headers.authorization && req.headers['content-type'] === object.mime) {
        const chunks = [];
        let size = 0;
        for await (const chunk of req) {
          size += chunk.length;
          if (size > object.size) return respond(res, 400, null);
          chunks.push(chunk);
        }
        if (size !== object.size) return respond(res, 400, null);
        object.bytes = Buffer.concat(chunks);
        return respond(res, 204);
      }
      if (req.method === 'GET' && object.saved) {
        res.writeHead(200, {'Content-Type': object.mime, 'Cache-Control': 'no-store'});
        return res.end(object.bytes);
      }
      return respond(res, 403, null);
    }
    if (route === 'GET /preview/temple.jpg') {
      const image = await readFile(new URL('../../assets/heritage/stitch-hero-temple.jpg', import.meta.url));
      res.writeHead(200, { 'Content-Type': 'image/jpeg', 'Cache-Control': 'no-store' });
      return res.end(image);
    }
    switch (route) {
      case 'POST /api/v1/auth/login': {
        const input = await readBody(req);
        const user = [account, member].find((entry) => entry.email === input.email);
        if (user && input.password === password) return ok({ ...issue(user), user });
        return respond(res, 401, null, 'INVALID_CREDENTIALS');
      }
      case 'POST /api/v1/auth/refresh': {
        const input = await readBody(req);
        const session = sessions.get(input.refreshToken);
        if (!session) return respond(res, 401, null);
        sessions.delete(input.refreshToken);
        return ok(issue(session.user));
      }
      case 'POST /api/v1/auth/logout': {
        const input = await readBody(req);
        sessions.delete(input.refreshToken);
        return respond(res, 204);
      }
    }

    const authorization = req.headers.authorization;
    const session = [...sessions.values()].find((entry) => authorization === `Bearer ${entry.accessToken}`);
    if (!session) {
      return respond(res, 401, null);
    }

    switch (route) {
      case 'GET /api/v1/users/me': return ok(session.user);
      case 'GET /api/v1/clans/1/restoration-usage':
        return respond(res, session.user.id === account.id ? 503 : 403, null);
      case 'GET /api/v1/clans/1/media-albums':
        return listing(album.name.toLowerCase().includes((query.get('keyword') ?? '').toLowerCase())
          ? [{ ...album, assetCount: albumMedia.length, coverViewUrl: previewImage }] : []);
      case 'GET /api/v1/clans/1/media-albums/1':
        return ok({ ...album, assetCount: albumMedia.length, assets: page(albumMedia, query) });
      case 'POST /api/v1/storage/presigned-upload-url': {
        const input = await readBody(req);
        if (input.targetType !== 'MEDIA_ASSET' ||
            !['image/jpeg', 'image/png', 'image/webp'].includes(input.contentType) ||
            !Number.isSafeInteger(input.fileSize) || input.fileSize < 1 || input.fileSize > 20 * 1024 * 1024 ||
            uploaded.size >= 15) return respond(res, 400, null);
        const id = randomUUID();
        const signature = randomUUID();
        const publicUrl = 'http://127.0.0.1:' + port + '/preview/upload/' + id;
        const expiresAt = Date.now() + 300000;
        uploaded.set(id, { userId: session.user.id, signature, publicUrl, expiresAt,
          mime: input.contentType, size: input.fileSize });
        return ok({ uploadUrl: publicUrl + '?signature=' + signature, publicUrl,
          httpMethod: 'PUT', expiresAt: new Date(expiresAt).toISOString(),
          requiredHeaders: {'Content-Type': input.contentType} });
      }
      case 'POST /api/v1/clans/1/media-assets': {
        const input = await readBody(req);
        const object = [...uploaded.values()].find((item) => item.publicUrl === input.fileUrl);
        if (input.albumId !== album.id || !object?.bytes || object.saved ||
            object.userId !== session.user.id || object.mime !== input.mimeType ||
            object.size !== input.fileSize || input.mediaType !== 'IMAGE' ||
            (input.caption != null && (typeof input.caption !== 'string' || input.caption.length > 255))) {
          return respond(res, 400, null);
        }
        const media = { id: albumMedia.length + 1, albumId: album.id, mediaType: 'IMAGE',
          viewUrl: object.publicUrl, caption: input.caption };
        albumMedia.unshift(media);
        object.saved = true;
        return respond(res, 201, media);
      }
      case 'GET /api/v1/reports/me':
        return listing(reports.filter((row) => row.userId === session.user.id)
          .map(({ submittedContent, userId, requestId, ...receipt }) => receipt));
      case 'POST /api/v1/clans/1/reports': {
        const input = await readBody(req);
        if (input.target?.type !== 'CLAN_WEBSITE' ||
            typeof input.description !== 'string' || input.description.trim().length < 10 ||
            input.description.trim().length > 4000 || typeof input.concernsOwner !== 'boolean' ||
            !['CONTENT_INACCURACY', 'PRIVACY_CONCERN', 'INAPPROPRIATE_CONTENT', 'OTHER'].includes(input.reasonCode) ||
            !/^[a-f0-9-]{36}$/.test(input.requestId ?? '')) return respond(res, 400, null);
        let row = reports.find((report) => report.userId === session.user.id && report.requestId === input.requestId);
        if (!row) {
          row = { id: reports.length + 1, status: 'PENDING', submittedAt: new Date().toISOString(),
            requestId: input.requestId, userId: session.user.id,
            submittedContent: { target: input.target, reasonCode: input.reasonCode,
              description: input.description.trim(), concernsOwner: input.concernsOwner } };
          reports.push(row);
        }
        return respond(res, 201, { id: row.id, status: row.status, submittedAt: row.submittedAt });
      }
      case 'GET /api/v1/clans': return listing([clan]);
      case 'GET /api/v1/clans/1': return ok(clan);
      case 'GET /api/v1/family-trees': return listing(query.get('clanId') === '1' ? [tree] : []);
      case 'GET /api/v1/clans/1/members':
        if (session.user.id !== account.id) return respond(res, 403, null);
        return listing([{ userId: account.id, fullName: account.fullName }]);
      case 'GET /api/v1/clans/1/events/responsible-candidates':
        return listing([{ userId: account.id, fullName: account.fullName }]);
      case 'GET /api/v1/clans/1/family-members': return listing([]);
      case 'GET /api/v1/clans/1/locations': return listing([place]);
      case 'GET /api/v1/clans/1/locations/1': return ok(place);
      case 'GET /api/v1/notifications': return listing([]);
      case 'GET /api/v1/notifications/preferences': return ok([]);
      case 'GET /api/v1/clans/1/events':
        return listing([...events.values()].filter((event) =>
          (!query.has('type') || event.type === query.get('type')) &&
          (!query.has('status') || event.status === query.get('status')) &&
          (!query.has('from') || (event.startTime && (event.endTime ?? event.startTime) >= query.get('from'))) &&
          (!query.has('to') || (event.startTime && event.startTime <= query.get('to')))));
      case 'POST /api/v1/clans/1/events': {
        if (session.user.id !== account.id) return respond(res, 403, null);
        const event = { ...eventFields(await readBody(req)), ...baseline, id: nextEvent++, status: 'DRAFT' };
        events.set(event.id, event);
        return ok(event);
      }
    }

    const match = /^\/api\/v1\/clans\/1\/events\/(\d+)(\/publish|\/notification-rules)?$/.exec(pathname);
    const event = match && events.get(Number(match[1]));
    if (event) {
      const suffix = match[2];
      if (req.method === 'GET' && !suffix) return ok(event);
      if (req.method === 'GET' && suffix === '/notification-rules') return ok([]);
      const publish = req.method === 'POST' && suffix === '/publish';
      if (publish || (req.method === 'PATCH' && !suffix)) {
        if (session.user.id !== account.id) return respond(res, 403, null);
        const input = await readBody(req);
        if (event.version !== input.expectedVersion) return respond(res, 409, null, 'EVENT_VERSION_CONFLICT');
        if (publish && (event.status !== 'DRAFT' || !event.startTime)) return respond(res, 400, null);
        const updated = {
          ...event, ...(publish ? { status: 'PUBLISHED' } : eventFields(input)),
          version: event.version + 1,
        };
        events.set(updated.id, updated);
        return ok(updated);
      }
    }

    const reportMatch = /^\/api\/v1\/reports\/me\/(\d+)$/.exec(pathname);
    if (req.method === 'GET' && reportMatch) {
      const row = reports.find((report) => report.id === Number(reportMatch[1]) && report.userId === session.user.id);
      if (row) {
        const { requestId, userId, ...detail } = row;
        return ok(detail);
      }
    }
    return respond(res, 404, null, 'NOT_IN_LOCAL_PREVIEW');
  } catch {
    return respond(res, 400, null, 'INVALID_LOCAL_PREVIEW_REQUEST');
  }
});

server.listen(port, host, () => console.log(`VietLineage preview: http://${host}:${port} (dữ liệu hư cấu)`));
