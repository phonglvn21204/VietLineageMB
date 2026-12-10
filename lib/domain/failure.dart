class AppFailure implements Exception {
  const AppFailure(this.message);
  final String message;

  @override
  String toString() => message;
}

class EventVersionConflict extends AppFailure {
  const EventVersionConflict(super.message);
}

class BranchGraphConflict extends AppFailure {
  const BranchGraphConflict(super.message);
}

class BranchGraphAccessFailure extends AppFailure {
  const BranchGraphAccessFailure(super.message);
}

class GuestAccessDenied extends AppFailure {
  const GuestAccessDenied(super.message);
}

class ReminderRuleVersionConflict extends AppFailure {
  const ReminderRuleVersionConflict(super.message);
}

class ReminderWriteBlocked extends AppFailure {
  const ReminderWriteBlocked(super.message);
}

class FinanceCommandRejected extends AppFailure {
  const FinanceCommandRejected(super.message);
}

class FinancePlanUnavailable extends AppFailure {
  const FinancePlanUnavailable(super.message);
}

class FinanceProofRestartRequired extends AppFailure {
  const FinanceProofRestartRequired(super.message);
}

class EmailVerificationRequiredFailure extends AppFailure {
  const EmailVerificationRequiredFailure(super.message);
}
