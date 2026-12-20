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
  runApp(KoursApp());
}

class KoursApp extends StatelessWidget {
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
      home: CustomerHomePage(),
    );
  }
}

class CustomerHomePage extends StatefulWidget {
  @override
  State<CustomerHomePage> createState() => _CustomerHomePageState();
}

class _CustomerHomePageState extends State<CustomerHomePage> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final TextEditingController _from = TextEditingController();
  final TextEditingController _to = TextEditingController();
  final TextEditingController _name = TextEditingController();
  final TextEditingController _phone = TextEditingController();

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
    }, onError: (_) {
      if (!mounted) return;
      setState(() => _err = 'تعذر الاتصال بالخدمة، تحقق من الإنترنت.');
    });
  }

  @override
  void dispose() {
    _rideSub?.cancel();
    _cfgSub?.cancel();
    _from.dispose();
    _to.dispose();
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  int get _custom => (_cfg['custom'] as num?)?.toInt() ?? 60;
  double get _mult => (_cfg['mult'] as num?)?.toDouble() ?? 1.0;
  int get _price => (_custom * _mult).round();
  bool get _open => _cfg['open'] != false;

  Future<void> _request() async {
    final String from = _from.text.trim();
    final String to = _to.text.trim();
    if (from.isEmpty || to.isEmpty) {
      setState(() => _err = 'يرجى كتابة مكان الانطلاق والوجهة.');
      return;
    }
    if (!_open) {
      setState(() => _err = 'الخدمة متوقفة مؤقتاً، حاول لاحقاً.');
      return;
    }
    setState(() {
      _busy = true;
      _err = null;
    });
    try {
      final DocumentReference ref = _db.collection('rides').doc();
      final String cname = _name.text.trim().isEmpty ? 'زبون' : _name.text.trim();
      final String cphone = _phone.text.replaceAll(RegExp(r'[^0-9]'), '');
      await ref.set({
        'id': ref.id,
        'from': from,
        'to': to,
        'price': _price,
        'status': 'requested',
        'cname': cname,
        'cphone': cphone,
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
      }, onError: (_) {
        if (!mounted) return;
        setState(() => _err = 'تعذر متابعة الطلب، تحقق من الاتصال.');
      });
      setState(() {
        _ride = {
          'status': 'requested',
          'from': from,
          'to': to,
          'price': _price,
          'cname': cname,
          'driver': '',
          'driverId': '',
          'stars': 0,
          'cancelled': false,
          'rated': false,
        };
      });
    } catch (_) {
      setState(() => _err = 'تعذر إرسال الطلب، حاول مرة أخرى.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _cancel() async {
    if (_rideRef == null) return;
    try {
      await _rideRef!.update({'status': 'done', 'cancelled': true, 'rated': true});
    } catch (_) {
      setState(() => _err = 'تعذر إلغاء الطلب.');
    }
  }

  Future<void> _rate(int n) async {
    if (_rideRef == null) return;
    try {
      await _rideRef!.update({'stars': n, 'rated': true});
    } catch (_) {
      setState(() => _err = 'تعذر إرسال التقييم.');
    }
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

  Future<void> _call(String phone) async {
    try {
      await launchUrl(Uri.parse('tel:+$phone'));
    } catch (_) {
      setState(() => _err = 'تعذر فتح تطبيق الاتصال.');
    }
  }

  Future<void> _wa(String phone) async {
    try {
      await launchUrl(
        Uri.parse('https://wa.me/$phone'),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      setState(() => _err = 'تعذر فتح واتساب.');
    }
  }

  BoxDecoration _cardDeco() => BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(color: Color(0x110E1633), blurRadius: 18, offset: Offset(0, 4)),
        ],
      );

  Widget _input(TextEditingController c, String hint, {TextInputType? type}) {
    return TextField(
      controller: c,
      keyboardType: type,
      decoration: InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: const Color(0xFFFAF6EA),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: kLine, width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: kPri, width: 1.5),
        ),
      ),
    );
  }

  Widget _row(String k, String v) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: kLine)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(k, style: const TextStyle(color: kMut)),
          Flexible(
            child: Text(
              v,
              textAlign: TextAlign.left,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionBtn(String label, IconData icon, Color color, VoidCallback onTap,
      {bool outline = false}) {
    return SizedBox(
      height: 50,
      child: ElevatedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 20),
        label: Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
        style: ElevatedButton.styleFrom(
          backgroundColor: outline ? Colors.white : color,
          foregroundColor: outline ? color : Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: outline ? const BorderSide(color: kLine, width: 1.5) : BorderSide.none,
          ),
        ),
      ),
    );
  }

  Widget _header() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('النعمة كورس',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: kPri)),
            Text('اطلب رحلتك الآن', style: TextStyle(fontSize: 12, color: kMut)),
          ],
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: _open ? kOk : kMut,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            _open ? 'الخدمة تعمل' : 'الخدمة متوقفة',
            style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }

  Widget _newRideForm() {
    return Container(
      decoration: _cardDeco(),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('من أين؟', style: TextStyle(fontSize: 13, color: kMut)),
          const SizedBox(height: 6),
          _input(_from, 'مكان الانطلاق'),
          const SizedBox(height: 14),
          const Text('إلى أين؟', style: TextStyle(fontSize: 13, color: kMut)),
          const SizedBox(height: 6),
          _input(_to, 'الوجهة'),
          const SizedBox(height: 14),
          const Text('الاسم (اختياري)', style: TextStyle(fontSize: 13, color: kMut)),
          const SizedBox(height: 6),
          _input(_name, 'اسمك'),
          const SizedBox(height: 14),
          const Text('رقم هاتفك للتواصل (اختياري)', style: TextStyle(fontSize: 13, color: kMut)),
          const SizedBox(height: 6),
          _input(_phone, '49144919', type: TextInputType.phone),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('السعر التقديري', style: TextStyle(fontSize: 14, color: kMut)),
              Text('$_price أ',
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: kPri)),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 52,
            child: ElevatedButton(
              onPressed: _busy ? null : _request,
              style: ElevatedButton.styleFrom(
                backgroundColor: kAcc,
                foregroundColor: kInk,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
                textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              child: Text(_busy ? 'جارٍ الإرسال…' : 'طلب رحلة'),
            ),
          ),
          if (_err != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(_err!, style: const TextStyle(color: kRed, fontWeight: FontWeight.w700)),
            ),
        ],
      ),
    );
  }

  Widget _rideCard() {
    final Map<String, dynamic> r = _ride ?? {};
    final String st = (r['status'] ?? 'requested').toString();
    final bool cancelled = r['cancelled'] == true;
    final String driver = (r['driver'] ?? '').toString();
    final String driverId = (r['driverId'] ?? '').toString();

    String title;
    Color tone = kPri;
    if (cancelled) {
      title = 'تم إلغاء الرحلة';
      tone = kRed;
    } else if (st == 'requested') {
      title = 'جارٍ البحث عن كابتن…';
    } else if (st == 'accepted') {
      title = 'الكابتن في الطريق إليك';
      tone = kOk;
    } else if (st == 'ongoing') {
      title = 'الرحلة جارية';
      tone = kOk;
    } else {
      title = 'وصلت بسلام';
      tone = kOk;
    }

    return Container(
      decoration: _cardDeco(),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: tone)),
          const SizedBox(height: 12),
          _row('من', (r['from'] ?? '').toString()),
          _row('إلى', (r['to'] ?? '').toString()),
          _row('السعر', '${r['price'] ?? 0} أ'),
          if (driver.isNotEmpty) _row('الكابتن', driver),
          const SizedBox(height: 14),
          if (!cancelled && (st == 'accepted' || st == 'ongoing') && driverId.isNotEmpty) ...[
            Row(
              children: [
                Expanded(child: _actionBtn('اتصال', Icons.call, kOk, () => _call(driverId))),
                const SizedBox(width: 10),
                Expanded(
                  child: _actionBtn('واتساب', Icons.chat, const Color(0xFF25D366), () => _wa(driverId)),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
          if (st == 'requested' && !cancelled) ...[
            _actionBtn('إلغاء الطلب', Icons.close, kRed, _cancel, outline: true),
            const SizedBox(height: 12),
          ],
          if (st == 'done' && !cancelled) ...[
            if (r['rated'] == true)
              const Text('شكراً لتقييمك', textAlign: TextAlign.center, style: TextStyle(color: kMut))
            else ...[
              const Text('قيّم الرحلة', textAlign: TextAlign.center, style: TextStyle(fontSize: 14, color: kMut)),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (i) {
                  final n = i + 1;
                  final on = ((r['stars'] as num?)?.toInt() ?? 0) >= n;
                  return IconButton(
                    icon: Icon(on ? Icons.star : Icons.star_border, color: kAcc, size: 32),
                    onPressed: () => _rate(n),
                  );
                }),
              ),
            ],
            const SizedBox(height: 10),
          ],
          if (cancelled || st == 'done')
            _actionBtn('طلب رحلة جديدة', Icons.refresh, kPri, _reset),
          if (_err != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(_err!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: kRed, fontWeight: FontWeight.w700)),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _header(),
              const SizedBox(height: 14),
              if (_ride == null) _newRideForm() else _rideCard(),
            ],
          ),
        ),
      ),
    );
  }
}
