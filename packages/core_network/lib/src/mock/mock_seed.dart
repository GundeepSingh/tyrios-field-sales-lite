import 'mock_models.dart';

class MockSeed {
  const MockSeed._();

  static const password = 'Pass@123';

  static const users = <MockUser>[
    MockUser(
      id: 'rep-1',
      email: 'rep1@tyrios.test',
      password: password,
      role: 'rep',
    ),
    MockUser(
      id: 'rep-2',
      email: 'rep2@tyrios.test',
      password: password,
      role: 'rep',
    ),
    MockUser(
      id: 'manager-1',
      email: 'manager@tyrios.test',
      password: password,
      role: 'manager',
    ),
  ];

  static List<MockLead> leads() {
    const statuses = ['new', 'contacted', 'qualified', 'won', 'lost'];
    return [
      for (var i = 1; i <= 30; i++)
        MockLead(
          id: 'lead-$i',
          name: 'Lead $i',
          company: 'Company $i',
          phone: '9876543${i.toString().padLeft(3, '0')}',
          status: statuses[i % statuses.length],
          assignedTo: i.isOdd ? 'rep-1' : 'rep-2',
          version: 1,
          updatedAt: DateTime.utc(2026).add(Duration(hours: i)),
        ),
    ];
  }
}
