import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';

// كود التسجيل للخدام الجدد (غيّره لو حبيت)
const kRegisterCode = 'KIDS2026';
const kClasses = ['خامسة ابتدائي', 'سادسة ابتدائي'];

String dayKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey: 'AIzaSyBPIy_yzGmettrT-pBLRfRJV3sDqY9ykqQ',
      appId: '1:990922902179:android:6a73499513e5691a8f4d16',
      messagingSenderId: '990922902179',
      projectId: 'kids-of-heaven',
      storageBucket: 'kids-of-heaven.firebasestorage.app',
    ),
  );
  runApp(const App());
}

class App extends StatelessWidget {
  const App({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Kids Of Heaven',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF3F51B5),
        useMaterial3: true,
      ),
      builder: (c, child) =>
          Directionality(textDirection: TextDirection.rtl, child: child!),
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (c, s) {
          if (s.connectionState == ConnectionState.waiting) {
            return const Scaffold(
                body: Center(child: CircularProgressIndicator()));
          }
          return s.data == null ? const LoginPage() : const Home();
        },
      ),
    );
  }
}

// ---------------- تسجيل الدخول ----------------
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final phone = TextEditingController();
  final pass = TextEditingController();
  final code = TextEditingController();
  bool register = false;
  bool busy = false;
  String? error;

  Future<void> submit() async {
    final p = phone.text.trim();
    if (p.length < 8 || pass.text.length < 6) {
      setState(() => error = 'اكتب رقم تليفون صحيح وباسورد 6 حروف على الأقل');
      return;
    }
    if (register && code.text.trim() != kRegisterCode) {
      setState(() => error = 'كود التسجيل غلط');
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final email = '$p@church.app';
      if (register) {
        await FirebaseAuth.instance
            .createUserWithEmailAndPassword(email: email, password: pass.text);
      } else {
        await FirebaseAuth.instance
            .signInWithEmailAndPassword(email: email, password: pass.text);
      }
    } on FirebaseAuthException catch (e) {
      setState(() => error = 'تعذّر الدخول (${e.code}). اتأكد من النت والبيانات.');
    } catch (e) {
      setState(() => error = 'حصلت مشكلة. اتأكد من النت.');
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Icon(Icons.child_care, size: 72, color: Color(0xFF3F51B5)),
                const SizedBox(height: 8),
                const Text('Kids Of Heaven',
                    style:
                        TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
                const SizedBox(height: 24),
                TextField(
                  controller: phone,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                      labelText: 'رقم التليفون', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: pass,
                  obscureText: true,
                  decoration: const InputDecoration(
                      labelText: 'الباسورد', border: OutlineInputBorder()),
                ),
                if (register) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: code,
                    decoration: const InputDecoration(
                        labelText: 'كود التسجيل (من أمين الخدمة)',
                        border: OutlineInputBorder()),
                  ),
                ],
                if (error != null) ...[
                  const SizedBox(height: 12),
                  Text(error!, style: const TextStyle(color: Colors.red)),
                ],
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: busy ? null : submit,
                    child: Text(register ? 'إنشاء حساب' : 'دخول'),
                  ),
                ),
                TextButton(
                  onPressed: () => setState(() => register = !register),
                  child: Text(register
                      ? 'عندي حساب؟ سجّل دخول'
                      : 'أول مرة؟ أنشئ حساب'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------- الشاشة الرئيسية ----------------
class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  int i = 0;
  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      const ScanPage(),
      const ChildrenPage(),
      const AttendancePage(),
    ];
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kids Of Heaven'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'خروج',
            onPressed: () => FirebaseAuth.instance.signOut(),
          ),
        ],
      ),
      body: pages[i],
      bottomNavigationBar: NavigationBar(
        selectedIndex: i,
        onDestinationSelected: (v) => setState(() => i = v),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.qr_code_scanner), label: 'مسح'),
          NavigationDestination(icon: Icon(Icons.groups), label: 'الأولاد'),
          NavigationDestination(icon: Icon(Icons.fact_check), label: 'الحضور'),
        ],
      ),
    );
  }
}

// ---------------- مسح الكود ----------------
class ScanPage extends StatefulWidget {
  const ScanPage({super.key});
  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  String? last;
  DateTime lastTime = DateTime(2000);
  String msg = 'وجّه الكاميرا على كود الطفل';
  Color color = Colors.indigo;

  Future<void> onCode(String id) async {
    final now = DateTime.now();
    if (id == last && now.difference(lastTime).inSeconds < 3) return;
    last = id;
    lastTime = now;
    final db = FirebaseFirestore.instance;
    try {
      final snap = await db.collection('children').doc(id).get();
      if (!snap.exists) {
        setState(() {
          msg = 'كود غير معروف';
          color = Colors.red;
        });
        return;
      }
      final c = snap.data()!;
      // بدون await عشان يشتغل أوفلاين ويتزامن بعدين
      db.collection('attendance').doc('${id}_${dayKey(now)}').set({
        'childId': id,
        'name': c['name'],
        'cls': c['cls'],
        'date': dayKey(now),
        'time': Timestamp.fromDate(now),
        'by': FirebaseAuth.instance.currentUser?.email ?? '',
      });
      setState(() {
        msg = '✅ ${c['name']} حضر';
        color = Colors.green;
      });
    } catch (e) {
      setState(() {
        msg = 'تعذّرت القراءة. افتح التطبيق على نت مرة لتحميل الأسماء.';
        color = Colors.red;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: MobileScanner(
            onDetect: (capture) {
              for (final b in capture.barcodes) {
                final v = b.rawValue;
                if (v != null && v.isNotEmpty) {
                  onCode(v);
                  break;
                }
              }
            },
          ),
        ),
        Container(
          width: double.infinity,
          color: color,
          padding: const EdgeInsets.all(16),
          child: Text(msg,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }
}

// ---------------- قائمة الأولاد ----------------
class ChildrenPage extends StatefulWidget {
  const ChildrenPage({super.key});
  @override
  State<ChildrenPage> createState() => _ChildrenPageState();
}

class _ChildrenPageState extends State<ChildrenPage> {
  String? filter;

  void addChild() {
    final name = TextEditingController();
    final phone = TextEditingController();
    String cls = kClasses[0];
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('إضافة طفل'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                    controller: name,
                    decoration: const InputDecoration(labelText: 'اسم الطفل')),
                TextField(
                    controller: phone,
                    keyboardType: TextInputType.phone,
                    decoration:
                        const InputDecoration(labelText: 'رقم ولي الأمر')),
                const SizedBox(height: 12),
                DropdownButton<String>(
                  value: cls,
                  isExpanded: true,
                  items: kClasses
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) => setS(() => cls = v!),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
            FilledButton(
              onPressed: () {
                if (name.text.trim().isEmpty) return;
                FirebaseFirestore.instance.collection('children').add({
                  'name': name.text.trim(),
                  'parentPhone': phone.text.trim(),
                  'cls': cls,
                  'created': Timestamp.now(),
                });
                Navigator.pop(ctx);
              },
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );
  }

  void showQr(String id, Map<String, dynamic> c) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(c['name'] ?? ''),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              color: Colors.white,
              padding: const EdgeInsets.all(8),
              child: QrImageView(data: id, size: 220),
            ),
            const SizedBox(height: 8),
            Text('${c['cls'] ?? ''}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              FirebaseFirestore.instance.collection('children').doc(id).delete();
              Navigator.pop(ctx);
            },
            child: const Text('حذف', style: TextStyle(color: Colors.red)),
          ),
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('إغلاق')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton(
          onPressed: addChild, child: const Icon(Icons.person_add)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                    label: const Text('الكل'),
                    selected: filter == null,
                    onSelected: (_) => setState(() => filter = null)),
                for (final c in kClasses)
                  ChoiceChip(
                      label: Text(c),
                      selected: filter == c,
                      onSelected: (_) => setState(() => filter = c)),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream:
                  FirebaseFirestore.instance.collection('children').snapshots(),
              builder: (c, s) {
                if (!s.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final docs = s.data!.docs
                    .where((d) => filter == null || d['cls'] == filter)
                    .toList()
                  ..sort((a, b) =>
                      '${a['name']}'.compareTo('${b['name']}'));
                if (docs.isEmpty) {
                  return const Center(child: Text('مفيش أولاد لسه. اضغط + للإضافة'));
                }
                return ListView.builder(
                  itemCount: docs.length,
                  itemBuilder: (c, i) {
                    final d = docs[i];
                    final m = d.data();
                    return ListTile(
                      leading: const Icon(Icons.qr_code_2),
                      title: Text('${m['name']}'),
                      subtitle: Text('${m['cls']}  •  ${m['parentPhone'] ?? ''}'),
                      onTap: () => showQr(d.id, m),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------- الحضور والغياب ----------------
class AttendancePage extends StatefulWidget {
  const AttendancePage({super.key});
  @override
  State<AttendancePage> createState() => _AttendancePageState();
}

class _AttendancePageState extends State<AttendancePage> {
  DateTime day = DateTime.now();

  Future<void> pickDay() async {
    final d = await showDatePicker(
      context: context,
      initialDate: day,
      firstDate: DateTime(2024),
      lastDate: DateTime.now(),
    );
    if (d != null) setState(() => day = d);
  }

  @override
  Widget build(BuildContext context) {
    final key = dayKey(day);
    final db = FirebaseFirestore.instance;
    return Column(
      children: [
        ListTile(
          leading: const Icon(Icons.calendar_today),
          title: Text('يوم $key'),
          trailing: const Icon(Icons.edit_calendar),
          onTap: pickDay,
        ),
        Expanded(
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: db.collection('children').snapshots(),
            builder: (c, kids) {
              if (!kids.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: db
                    .collection('attendance')
                    .where('date', isEqualTo: key)
                    .snapshots(),
                builder: (c, att) {
                  final present = <String>{
                    for (final d in att.data?.docs ?? []) d['childId'] as String
                  };
                  final list = kids.data!.docs.toList()
                    ..sort((a, b) =>
                        '${a['name']}'.compareTo('${b['name']}'));
                  final p = list.where((d) => present.contains(d.id)).length;
                  return Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(8),
                        child: Text(
                            'حضر $p  •  غاب ${list.length - p}  •  الإجمالي ${list.length}',
                            style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.bold)),
                      ),
                      Expanded(
                        child: ListView.builder(
                          itemCount: list.length,
                          itemBuilder: (c, i) {
                            final d = list[i];
                            final isP = present.contains(d.id);
                            return ListTile(
                              leading: Icon(
                                  isP ? Icons.check_circle : Icons.cancel,
                                  color: isP ? Colors.green : Colors.red),
                              title: Text('${d['name']}'),
                              subtitle: Text('${d['cls']}'),
                              onTap: () {
                                final ref = db
                                    .collection('attendance')
                                    .doc('${d.id}_$key');
                                if (isP) {
                                  ref.delete();
                                } else {
                                  ref.set({
                                    'childId': d.id,
                                    'name': d['name'],
                                    'cls': d['cls'],
                                    'date': key,
                                    'time': Timestamp.now(),
                                    'by': FirebaseAuth
                                            .instance.currentUser?.email ??
                                        '',
                                  });
                                }
                              },
                            );
                          },
                        ),
                      ),
                    ],
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
