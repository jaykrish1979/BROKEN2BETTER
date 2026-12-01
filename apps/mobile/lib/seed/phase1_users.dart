/// Stable Phase 1 identities. Skip OTP; JWT is not in this slice.
class Phase1User {
  const Phase1User({required this.id, required this.email, required this.displayName});

  final String id;
  final String email;
  final String displayName;

  @override
  bool operator ==(Object other) => other is Phase1User && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

const phase1Jayan = Phase1User(
  id: '11111111-1111-4111-8111-111111111111',
  email: 'jayan@jasp.local',
  displayName: 'Jayan',
);

const phase1Shinoj = Phase1User(
  id: '22222222-2222-4222-8222-222222222222',
  email: 'shinoj@jasp.local',
  displayName: 'Shinoj',
);
