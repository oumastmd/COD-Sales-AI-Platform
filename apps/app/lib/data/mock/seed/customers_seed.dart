// Ported from CUST and CU in prototype/canvas/Main.dc.html.
import '../../models/customer.dart';

/// The 25 customers. k1 (Rania) only writes during the guided demo.
List<Customer> seedCustomers() => [
  for (final (i, (id, name, city, phone)) in _rows.indexed)
    Customer(id: id, name: name, city: city, phone: phone, avatarHue: i % avatarHueCount),
];

/// Number of avatar colours, cycled over the customers (`AVC`).
const avatarHueCount = 7;

const _rows = [
  ('k1', 'Rania El Idrissi', 'Agadir', '+212 661 23 45 67'),
  ('k2', 'Khadija Elalami', 'Agadir', '+212 662 48 19 73'),
  ('k3', 'Imane Rachidi', 'Tiznit', '+212 663 70 12 55'),
  ('k4', 'Nora Amrani', 'Marrakech', '+212 664 31 08 92'),
  ('k5', 'Hajar Mansouri', 'Casablanca', '+212 665 92 44 10'),
  ('k6', 'Sanaa Tazi', 'Rabat', '+212 667 15 63 28'),
  ('k7', 'Meryem Kettani', 'Agadir', '+212 668 40 77 31'),
  ('k8', 'Yasmine Ouazzani', 'Fès', '+212 669 58 21 04'),
  ('k9', 'Ghita Bennis', 'Casablanca', '+212 675 21 90 44'),
  ('k10', 'Zineb Alaoui', 'Agadir', '+212 676 33 18 62'),
  ('k11', 'Oumaima Tahiri', 'Tanger', '+212 677 84 02 19'),
  ('k12', 'Kenza Moussaoui', 'Agadir', '+212 678 26 55 83'),
  ('k13', 'Fatima-Zahra Lahlou', 'Marrakech', '+212 679 61 37 40'),
  ('k14', 'Siham Daoudi', 'Rabat', '+212 610 72 49 16'),
  ('k15', 'Wiam Naciri', 'Agadir', '+212 611 05 83 27'),
  ('k16', 'Amal Zerouali', 'Fès', '+212 612 47 20 68'),
  ('k17', 'Chaimae Rami', 'Casablanca', '+212 613 88 14 39'),
  ('k18', 'Hind Berrada', 'Agadir', '+212 614 29 66 05'),
  ('k19', 'Ikram Lamrani', 'Tanger', '+212 615 53 91 72'),
  ('k20', 'Btissam Kabbaj', 'Agadir', '+212 616 70 38 24'),
  ('k21', 'Nadia Hamdouchi', 'Rabat', '+212 617 12 85 46'),
  ('k22', 'Loubna Haddad', 'Agadir', '+212 618 94 27 13'),
  ('k23', 'Asmae Fassi', 'Marrakech', '+212 619 36 50 81'),
  ('k24', 'Houda Sebti', 'Casablanca', '+212 620 81 42 97'),
  ('k25', 'Najat Bouzidi', 'Agadir', '+212 621 57 03 64'),
];
