import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';

const FirebaseOptions kFbOptions = FirebaseOptions(
  apiKey: 'AIzaSyCrzEkjlSElVo8mLXhIYD8M0FFwhu-LxuA',
  authDomain: 'nema-kours.firebaseapp.com',
  projectId: 'nema-kours',
  storageBucket: 'nema-kours.firebasestorage.app',
  messagingSenderId: '225649832879',
  appId: '1:225649832879:web:15fc3ea3376d0a0dc0f55a',
);

const Color kBg = Color(0xFFF1E9D6);
const Color kInk = Color(0xFF1C2036);
const Color kPri = Color(0xFF1F2A5A);
const Color kAcc = Color(0xFFE3A72F);
const Color kMut = Color(0xFF6D6A60);
const Color kOk = Color(0xFF2E7D5B);
const Color kRed = Color(0xFFC0392B);
const Color kLine = Color(0xFFE4DCC6);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp();
  } catch (_) {
    await Firebase.initializeApp(options: kFbOptions);
  }
  runApp(KoursCustomerApp());
}

class KoursCustomerApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'النعمة كورس',
      theme: ThemeData(
        scaffoldBackgroundColor: kBg,
        primaryColor: kPri,
        colorScheme: const ColorScheme.light(primary: kPri, secondary: kAcc),
      ),
      builder: (ctx, child) =>
          Directionality(textDirection: TextDirection.rtl, child: child ?? const SizedBox()),
      home: CustomerHome(),
    );
  }
}

class CustomerHome extends StatefulWidget {
  @override
  State<CustomerHome> createState() => _CustomerHomeState();
}

class _CustomerHomeState extends State<CustomerHome> {
  final _db = FirebaseFirestore.instance;
  final _from = TextEditingController();
  final _to = TextEditingController();

  DocumentReference? _rideRef;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _rideSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _cfgSub;

  Map<String, dynamic>? _ride;
  Map<String, dynamic> _cfg = {};
  bool _busy = false;
  String? _err;

  @override
  void initState() {
    super.initState();
    _cfgSub = _db.collection('settings').doc('main').snapshots().listen((snap) {
      if (!mounted) return;
      setState(() => _cfg = snap.data() ?? {});
    });
  }

  @override
  void dispose() {
    _rideSub?.cancel();
    _cfgSub?.cancel();
    _from.dispose();
    _to.dispose();
    super.dispose();
  }

  int get _price => (((_cfg['custom'] as num?)?.toInt() ?? 60) * ((_cfg['mult'] as num?)?.toDouble() ?? 1.0)).round();
  bool get _open => _cfg['open'] != false;

  Future<void> _request() async {
    final from = _from.text.trim();
    final to = _to.text.trim();
    if (from.isEmpty || to.isEmpty) {
      setState(() => _err = 'اكتب مكان الانطلاق والوجهة.');
      return;
    }
    if (!_open) {
      setState(() => _err = 'الخدمة متوقفة مؤقتاً.');
      return;
    }
    setState(() {
      _busy = true;
      _err = null;
    });
    try {
      final ref = _db.collection('rides').doc();
      await ref.set({
        'id': ref.id,
        'from': from,
        'to': to,
        'price': _price,
        'status': 'requested',
        'cname': 'زبون',
        'cphone': '',
        'driver': '',
        'driverId': '',
        't': DateTime.now().millisecondsSinceEpoch,
        'stars': 0,
        'cancelled': false,
        'rated': false,
      });
      _rideRef = ref;
      _rideSub?.cancel();
      _rideSub = ref.snapshots().listen((snap) {
        if (!mounted) return;
        setState(() => _ride = snap.data());
      });
      setState(() {
        _ride = {
          'status': 'requested',
          'from': from,
          'to': to,
          'price': _price,
          'driver': '',
          'driverId': '',
          'stars': 0,
          'cancelled': false,
          'rated': false,
        };
      });
    } catch (_) {
      setState(() => _err = 'تعذر إرسال الطلب.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _cancel() async {
    if (_rideRef == null) return;
    await _rideRef!.update({'status': 'done', 'cancelled': true, 'rated': true});
  }

  Future<void> _rate(int n) async {
    if (_rideRef == null) return;
    await _rideRef!.update({'stars': n, 'rated': true});
  }

  void _reset() {
    _rideSub?.cancel();
    _rideSub = null;
    _rideRef = null;
    setState(() {
      _ride = null;
      _err = null;
      _from.clear();
      _to.clear();
    });
  }

  Future<void> _call(String phone) async => await launchUrl(Uri.parse('tel:+$phone'));
  Future<void> _wa(String phone) async => await launchUrl(Uri.parse('https://wa.me/$phone'), mode: LaunchMode.externalApplication);

  Widget _card({required Widget child}) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22)),
        child: child,
      );

  @override
  Widget build(BuildContext context) {
    final r = _ride ?? {};
    final st = (r['status'] ?? 'requested').toString();
    final cancelled = r['cancelled'] == true;
    final driver = (r['driver'] ?? '').toString();
    final driverId = (r['driverId'] ?? '').toString();

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text('النعمة كورس', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: kPri)),
            const Text('اطلب كورس بتحديد المكان والوجهة', style: TextStyle(color: kMut)),
            const SizedBox(height: 14),
            if (_ride == null)
              _card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text('من أين؟ (مكان الانطلاق يدوياً)', style: TextStyle(color: kMut, fontSize: 13)),
                    TextField(controller: _from, decoration: const InputDecoration(hintText: 'اكتب المكان هنا')),
                    const SizedBox(height: 12),
                    const Text('إلى أين؟ (الوجهة يدوياً)', style: TextStyle(color: kMut, fontSize: 13)),
                    TextField(controller: _to, decoration: const InputDecoration(hintText: 'اكتب الوجهة هنا')),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('السعر التقديري', style: TextStyle(color: kMut)),
                        Text('$_price أ', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: kPri)),
                      ],
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      height: 50,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: kAcc, foregroundColor: kInk, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24))),
                        onPressed: _busy ? null : _request,
                        child: Text(_busy ? 'جارٍ الإرسال…' : 'طلب كورس', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                      ),
                    ),
                    if (_err != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(_err!, style: const TextStyle(color: kRed))),
                  ],
                ),
              )
            else
              _card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      cancelled ? 'تم إلغاء الرحلة' : st == 'requested' ? 'جارٍ البحث عن كابتن…' : st == 'accepted' ? 'الكابتن في الطريق إليك' : st == 'ongoing' ? 'الرحلة جارية' : 'وصلت بسلام',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: cancelled ? kRed : (st == 'requested' ? kPri : kOk)),
                    ),
                    const SizedBox(height: 12),
                    Text('من: ${r['from']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text('إلى: ${r['to']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text('السعر: ${r['price']} أ', style: const TextStyle(fontWeight: FontWeight.w700)),
                    if (driver.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text('الكابتن: $driver', style: const TextStyle(fontWeight: FontWeight.w800, color: kOk)),
                    ],
                    const SizedBox(height: 14),
                    if (!cancelled && (st == 'accepted' || st == 'ongoing') && driverId.isNotEmpty) ...[
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(backgroundColor: kOk, foregroundColor: Colors.white),
                              onPressed: () => _call(driverId),
                              icon: const Icon(Icons.call),
                              label: const Text('اتصال بالكابتن'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF25D366), foregroundColor: Colors.white),
                              onPressed: () => _wa(driverId),
                              icon: const Icon(Icons.chat),
                              label: const Text('واتساب'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                    ],
                    if (st == 'requested' && !cancelled)
                      OutlinedButton(onPressed: _cancel, child: const Text('إلغاء الطلب', style: TextStyle(color: kRed))),
                    if (st == 'done' && !cancelled) ...[
                      if (r['rated'] != true)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(
                            5,
                            (i) => IconButton(
                              icon: const Icon(Icons.star_border, color: kAcc, size: 32),
                              onPressed: () => _rate(i + 1),
                            ),
                          ),
                        ),
                      const SizedBox(height: 8),
                    ],
                    if (cancelled || st == 'done')
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: kPri, foregroundColor: Colors.white),
                        onPressed: _reset,
                        child: const Text('طلب كورس جديد'),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
