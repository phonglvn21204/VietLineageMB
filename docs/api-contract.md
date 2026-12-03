# API contract (base)

Sources: [BE](https://github.com/phonglvn21204/VietLineage), [FE workspace repository](https://github.com/dbao3175/VietLineage---FrontEnd/blob/main/src/features/backend-workspace/repository.ts).
Static inspection of main branch, not live integration testing.

| Method | Path (after /api/v1) | Request / response data |
|---|---|---|
| POST | /auth/login | email, password → accessToken, refreshToken, user |
| POST | /auth/refresh | refreshToken → rotated token pair |
| POST | /auth/logout | refreshToken → void |
| GET | /users/me | Account |
| GET | /clans?page=0&size=20 | PageResponse of Clan |
| GET | /clans/{id} | Clan |
| GET | /family-trees?clanId={id}&page=0&size=20 | PageResponse of FamilyTree |
| GET | /clans/{id}/events?page=0&size=20 | PageResponse of EventSummary |

Envelope: status (integer), message, optional errorCode, optional data, timestamp.
Pages use content and last. Protected reads use Authorization: Bearer <accessToken>.
Refresh body is supported by AuthController, independent of browser cookies.
No local role inference. Verify backend access for every clan and resource.
Do not add token logging or retry mutations blindly.
Future modules should add domain interfaces and typed DTO mappings after checking backend controllers.

Graph rendering next: GET /family-trees/{id}/graph, validated scope, nodes and edges,
then interactive layout. Do not treat a tree list as graph functionality.
