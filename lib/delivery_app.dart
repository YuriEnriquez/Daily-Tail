import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import 'carto_config.dart';
import 'firebase_options.dart';
import 'package:firebase_core/firebase_core.dart';

final Map<String, Future<LatLng?>> _geocodeRequests = {};
Future<void> _geocodeQueue = Future<void>.value();
DateTime? _lastGeocodeAt;
Future<Position?>? _driverPositionRequest;
final Map<String, Future<String?>> _distanceRequests = {};

Future<LatLng?> _geocodeAddress(String address) {
  final key = address.trim().toLowerCase();
  return _geocodeRequests.putIfAbsent(key, () {
    final task = _geocodeQueue.then((_) async {
      final wait = _lastGeocodeAt?.add(const Duration(seconds: 1)).difference(DateTime.now());
      if (wait != null && !wait.isNegative) await Future<void>.delayed(wait);
      _lastGeocodeAt = DateTime.now();
      final query = Uri.encodeQueryComponent('$address, Philippines');
      final response = await http.get(
        Uri.parse('https://nominatim.openstreetmap.org/search?q=$query&format=jsonv2&limit=1'),
        headers: const {'User-Agent': 'DailyTailDelivery/1.0'},
      );
      final rows = jsonDecode(response.body) as List;
      if (rows.isEmpty) return null;
      final row = rows.first as Map;
      return LatLng(double.parse(row['lat']), double.parse(row['lon']));
    });
    _geocodeQueue = task.then<void>((_) {}, onError: (_) {});
    return task;
  });
}

Future<Position?> _currentDriverPosition() => _driverPositionRequest ??= () async {
      try {
        if (!await Geolocator.isLocationServiceEnabled()) return null;
        var permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) return null;
        return Geolocator.getCurrentPosition();
      } catch (_) { return null; }
    }();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const DailyTailDeliveryApp());
}

class DailyTailDeliveryApp extends StatelessWidget {
  const DailyTailDeliveryApp({super.key});
  static const teal = Color(0xff1cbfc4);
  static const deepBlue = Color(0xff376d9d);
  static const orange = Color(0xffe99a00);
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Daily Tail Delivery',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: teal, primary: deepBlue, secondary: orange, surface: const Color(0xfff4fbfb)),
          scaffoldBackgroundColor: const Color(0xfff1f9f9),
          useMaterial3: true,
          appBarTheme: const AppBarTheme(backgroundColor: Color(0xff1cbfc4), foregroundColor: Color(0xff18394d), centerTitle: false, elevation: 0),
          cardTheme: const CardThemeData(color: Colors.white, elevation: 1, margin: EdgeInsets.only(bottom: 12)),
          inputDecorationTheme: InputDecorationTheme(filled: true, fillColor: const Color(0xfff7fbfc), border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xffd7e8e9))), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xffd7e8e9))), focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: deepBlue, width: 1.5))),
        ),
        home: const _DeliverySignIn(),
      );
}

class _DeliverySignIn extends StatefulWidget {
  const _DeliverySignIn();
  @override
  State<_DeliverySignIn> createState() => _DeliverySignInState();
}

class _DeliverySignInState extends State<_DeliverySignIn> {
  final email = TextEditingController();
  final password = TextEditingController();
  bool busy = false;
  String? error;
  @override
  void dispose() { email.dispose(); password.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          final user = snapshot.data;
          if (user != null) return _DriverHome(user: user);
          return Scaffold(
            body: SafeArea(child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 500), child: SingleChildScrollView(padding: const EdgeInsets.all(22), child: Column(children: [
              const SizedBox(height: 20),
              Container(width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 10), decoration: BoxDecoration(color: DailyTailDeliveryApp.teal, borderRadius: BorderRadius.circular(30)), child: Image.asset('assets/images/Daily_Tail_Delivery_Logo.png', height: 190, fit: BoxFit.contain)),
              const SizedBox(height: 20),
              Card(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)), child: Padding(padding: const EdgeInsets.all(24), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text('Welcome, driver', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 6), Text('Sign in to see your assigned deliveries.', style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: Colors.blueGrey)),
                const SizedBox(height: 22), TextField(controller: email, keyboardType: TextInputType.emailAddress, textInputAction: TextInputAction.next, decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.email_outlined))),
                const SizedBox(height: 14), TextField(controller: password, obscureText: true, onSubmitted: (_) {}, decoration: const InputDecoration(labelText: 'Password', prefixIcon: Icon(Icons.lock_outline))),
                if (error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(error!, style: const TextStyle(color: Colors.red))),
                const SizedBox(height: 20), SizedBox(height: 54, child: FilledButton.icon(onPressed: busy ? null : () async {
                  setState(() { busy = true; error = null; });
                  try { await FirebaseAuth.instance.signInWithEmailAndPassword(email: email.text.trim(), password: password.text); }
                  catch (e) { setState(() => error = e.toString()); }
                  finally { if (mounted) setState(() => busy = false); }
                }, icon: busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.login), label: Text(busy ? 'Signing in…' : 'Sign in'))),
                const SizedBox(height: 12), const Text('Authorized Daily Tail delivery accounts only', textAlign: TextAlign.center, style: TextStyle(color: Colors.blueGrey)),
              ]))),
              const SizedBox(height: 20),
            ]))))),
          );
        },
      );
}

class _DriverHome extends StatefulWidget {
  final User user;
  const _DriverHome({required this.user});
  @override
  State<_DriverHome> createState() => _DriverHomeState();
}

class _DriverHomeState extends State<_DriverHome> {
  static const apiRoot = 'https://daily-tail-profile-api.daily-tail-profile-api.workers.dev';
  final client = http.Client();
  List<Map<String, dynamic>> deliveries = [];
  bool busy = false;
  bool shiftStarted = false;
  String? error;
  int tab = 0;

  Future<Map<String, dynamic>> request(String path, {Map<String, dynamic>? body}) async {
    final response = body == null
        ? await client.get(Uri.parse('$apiRoot$path'), headers: {'Authorization': 'Bearer ${await widget.user.getIdToken()}'})
        : await client.post(Uri.parse('$apiRoot$path'), headers: {'Authorization': 'Bearer ${await widget.user.getIdToken()}', 'Content-Type': 'application/json'}, body: jsonEncode(body));
    final data = jsonDecode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) throw StateError(data is Map ? data['error']?.toString() ?? 'Request failed.' : 'Request failed.');
    return Map<String, dynamic>.from(data as Map);
  }

  Future<void> load() async {
    _distanceRequests.clear();
    _geocodeRequests.clear();
    _driverPositionRequest = null;
    setState(() { busy = true; error = null; });
    try { final data = await request('/api/delivery/assigned'); deliveries = (data['deliveries'] as List? ?? []).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList(); shiftStarted = deliveries.any((d) => d['status'] == 'out_for_delivery'); }
    catch (e) { error = e.toString().replaceFirst('Bad state: ', ''); }
    finally { if (mounted) setState(() => busy = false); }
  }

  @override
  void initState() { super.initState(); load(); }
  @override
  void dispose() { client.close(); super.dispose(); }

  Future<void> startShift() async {
    try { final result = await request('/api/delivery/start-shift', body: {}); shiftStarted = true; await load(); if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Shift started · ${result['ordersUpdated']} deliveries are out for delivery.'))); }
    catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()))); }
  }

  @override
  Widget build(BuildContext context) {
    final history = deliveries.where((d) => ['successful_delivery', 'unsuccessful_delivery'].contains(d['status'])).toList();
    final active = deliveries.where((d) => ['ready_for_delivery', 'out_for_delivery'].contains(d['status'])).toList();
    final shown = tab == 1 ? history : active;
    return Scaffold(
      appBar: AppBar(title: Row(children: [ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.asset('assets/images/Daily_Tail_Delivery_Logo.png', width: 58, height: 46, fit: BoxFit.cover)), const SizedBox(width: 10), const Text('Daily Tail Delivery', style: TextStyle(fontWeight: FontWeight.w800))]), actions: [IconButton(onPressed: load, tooltip: 'Refresh', icon: const Icon(Icons.refresh)), IconButton(onPressed: () => FirebaseAuth.instance.signOut(), tooltip: 'Sign out', icon: const Icon(Icons.logout))]),
      body: Column(children: [
        if (tab == 0) Padding(padding: const EdgeInsets.fromLTRB(12, 14, 12, 6), child: SizedBox(width: double.infinity, height: 52, child: FilledButton.icon(onPressed: shiftStarted ? null : startShift, icon: const Icon(Icons.play_arrow), label: Text(shiftStarted ? 'Shift started' : 'Start shift')))),
        if (error != null)
          Padding(
            padding: const EdgeInsets.all(12),
            child: Card(
              color: const Color(0xffffe9e5),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Text(
                  error!,
                  style: const TextStyle(color: Color(0xff9e3426)),
                ),
              ),
            ),
          ),
        if (busy) const LinearProgressIndicator(),
        Expanded(child: shown.isEmpty ? Center(child: Text(tab == 0 ? 'No deliveries assigned yet.' : 'No completed deliveries yet.')) : RefreshIndicator(onRefresh: load, child: ListView.builder(padding: const EdgeInsets.all(12), itemCount: shown.length, itemBuilder: (context, i) => _DeliveryCard(order: shown[i], api: request, onChanged: load)))),
      ]),
      bottomNavigationBar: NavigationBar(selectedIndex: tab, onDestinationSelected: (value) => setState(() => tab = value), destinations: const [NavigationDestination(icon: Icon(Icons.local_shipping_outlined), label: 'Deliveries'), NavigationDestination(icon: Icon(Icons.history), label: 'History')]),
    );
  }
}

class _DeliveryCard extends StatelessWidget {
  final Map<String, dynamic> order;
  final Future<Map<String, dynamic>> Function(String, {Map<String, dynamic>? body}) api;
  final Future<void> Function() onChanged;
  const _DeliveryCard({required this.order, required this.api, required this.onChanged});
  Future<void> _beginDelivery(BuildContext context) async {
    try {
      if (order['status'] != 'out_for_delivery') {
        await api('/api/delivery/start', body: {'orderId': order['id']});
      }
      await onChanged();
      if (!context.mounted) return;
      await Navigator.push(context, MaterialPageRoute(builder: (_) => _DeliveryMapPage(order: order, api: api, onChanged: onChanged)));
    } catch (error) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString().replaceFirst('Bad state: ', ''))));
    }
  }
  Future<String?> _distanceFromDriver() => _distanceRequests.putIfAbsent(order['address'].toString(), () async {
        try {
          final here = await _currentDriverPosition();
          final lat = (order['latitude'] as num?)?.toDouble();
          final lon = (order['longitude'] as num?)?.toDouble();
          final target = lat != null && lon != null
              ? LatLng(lat, lon)
              : await _geocodeAddress(order['address'].toString());
          if (here == null || target == null) return null;
          final km = const Distance().as(LengthUnit.Kilometer, LatLng(here.latitude, here.longitude), target);
          return km.toStringAsFixed(1);
        } catch (_) { return null; }
      });
  @override
  Widget build(BuildContext context) {
    final items = order['items'] as List? ?? [];
    final status = order['status'];
    final cardColor = status == 'successful_delivery' ? const Color(0xffe3f5e7) : status == 'unsuccessful_delivery' ? const Color(0xffffe6e6) : null;
    return Card(color: cardColor, margin: const EdgeInsets.only(bottom: 12), child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Order ${order['id']}', style: Theme.of(context).textTheme.titleLarge),
      Text('SKU: ${items.map((e) => (e as Map)['sku']).join(', ')}'),
      ...items.map((raw) { final item = raw as Map; return Text('${item['name']} · SKU ${item['sku']} · Qty ${item['quantity']}'); }),
      Text('Receiver: ${order['buyerName'] ?? ''}'), Text('Contact: ${order['buyerPhone'] ?? '—'}'), Text('Address: ${order['address'] ?? ''}'),
      Text('Payment: ${order['paymentMethod'] ?? '—'}'), if ((order['instructions'] ?? '').toString().isNotEmpty) Text('Instructions: ${order['instructions']}'),
      if (['ready_for_delivery','out_for_delivery'].contains(order['status'])) FutureBuilder<String?>(future: _distanceFromDriver(), builder: (context, snapshot) => snapshot.data == null ? const SizedBox.shrink() : Text('About ${snapshot.data} km from you (straight-line estimate)')),
      const SizedBox(height: 10), Text('Status: ${order['status']}'),
      if ((order['cancelReason'] ?? '').toString().isNotEmpty) Text('Reason: ${order['cancelReason']}'),
      if ((order['proof'] ?? '').toString().startsWith('data:image/'))
        Padding(padding: const EdgeInsets.only(top: 10), child: Image.memory(base64Decode(order['proof'].toString().split(',').last), height: 180, fit: BoxFit.cover)),
      if (['ready_for_delivery','out_for_delivery'].contains(order['status'])) Wrap(spacing: 8, children: [
        FilledButton.icon(
          onPressed: () => _beginDelivery(context),
          icon: Icon(order['status'] == 'out_for_delivery' ? Icons.play_arrow : Icons.map),
          label: Text(order['status'] == 'out_for_delivery' ? 'Continue delivery' : 'Start delivery'),
        ),
        if ((order['buyerPhone'] ?? '').toString().isNotEmpty) IconButton(onPressed: () => launchUrl(Uri(scheme: 'tel', path: order['buyerPhone'].toString())), icon: const Icon(Icons.call)),
        if ((order['buyerPhone'] ?? '').toString().isNotEmpty) IconButton(onPressed: () => launchUrl(Uri(scheme: 'sms', path: order['buyerPhone'].toString())), icon: const Icon(Icons.sms_outlined)),
      ]),
    ])));
  }
}

class _DeliveryMapPage extends StatefulWidget {
  final Map<String, dynamic> order;
  final Future<Map<String, dynamic>> Function(String, {Map<String, dynamic>? body}) api;
  final Future<void> Function() onChanged;
  const _DeliveryMapPage({required this.order, required this.api, required this.onChanged});
  @override
  State<_DeliveryMapPage> createState() => _DeliveryMapPageState();
}

class _DeliveryMapPageState extends State<_DeliveryMapPage> {
  LatLng? destination;
  String? mapError;
  @override
  void initState() { super.initState(); _loadDestination(); }
  Future<void> _loadDestination() async {
    final lat = (widget.order['latitude'] as num?)?.toDouble();
    final lon = (widget.order['longitude'] as num?)?.toDouble();
    if (lat != null && lon != null && lat >= -90 && lat <= 90 && lon >= -180 && lon <= 180) {
      if (mounted) setState(() => destination = LatLng(lat, lon));
      return;
    }
    await _geocode();
  }
  Future<void> _geocode() async {
    try {
      final found = await _geocodeAddress(widget.order['address'].toString());
      if (found == null) throw StateError('Could not locate this address. Check it with the receiver.');
      if (mounted) setState(() => destination = found);
    } catch (e) { if (mounted) setState(() => mapError = e.toString().replaceFirst('Bad state: ', '')); }
  }
  Future<void> _directions() async {
    if (destination == null) return;
    final choice = await showModalBottomSheet<String>(context: context, builder: (ctx) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [ListTile(title: const Text('Google Maps'), leading: const Icon(Icons.map), onTap: () => Navigator.pop(ctx, 'google')), ListTile(title: const Text('Waze'), leading: const Icon(Icons.navigation), onTap: () => Navigator.pop(ctx, 'waze'))])));
    if (choice == 'google') await launchUrl(Uri.parse('https://www.google.com/maps/dir/?api=1&destination=${destination!.latitude},${destination!.longitude}'), mode: LaunchMode.externalApplication);
    if (choice == 'waze') await launchUrl(Uri.parse('https://waze.com/ul?ll=${destination!.latitude},${destination!.longitude}&navigate=yes'), mode: LaunchMode.externalApplication);
  }
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: Text('Order ${widget.order['id']}')), body: Column(children: [
    Expanded(child: destination == null ? Center(child: Text(mapError ?? 'Finding recipient address…')) : FlutterMap(options: MapOptions(initialCenter: destination!, initialZoom: 15), children: [TileLayer(urlTemplate: cartoTileUrlTemplate, userAgentPackageName: 'com.dailytail.app'), MarkerLayer(markers: [Marker(point: destination!, width: 48, height: 48, child: const Icon(Icons.location_pin, color: Colors.red, size: 46))]), RichAttributionWidget(attributions: const [TextSourceAttribution('© OpenStreetMap contributors'), TextSourceAttribution('© CARTO')])])),
    SafeArea(top: false, child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Text('SKU: ${(widget.order['items'] as List? ?? []).map((e) => (e as Map)['sku']).join(', ')}', style: const TextStyle(fontWeight: FontWeight.bold)), Text('${widget.order['address']}'), const SizedBox(height: 8), Wrap(alignment: WrapAlignment.spaceBetween, children: [OutlinedButton.icon(onPressed: destination == null ? null : _directions, icon: const Icon(Icons.directions), label: const Text('Directions')), if ((widget.order['buyerPhone'] ?? '').toString().isNotEmpty) IconButton(onPressed: () => launchUrl(Uri(scheme: 'tel', path: widget.order['buyerPhone'].toString())), icon: const Icon(Icons.call)), if ((widget.order['buyerPhone'] ?? '').toString().isNotEmpty) IconButton(onPressed: () => launchUrl(Uri(scheme: 'sms', path: widget.order['buyerPhone'].toString())), icon: const Icon(Icons.sms_outlined)), FilledButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => _DeliveryFinishPage(order: widget.order, api: widget.api, onChanged: widget.onChanged))), child: const Text('Finish delivery'))])]))),
  ]));
}

class _DeliveryFinishPage extends StatefulWidget {
  final Map<String, dynamic> order;
  final Future<Map<String, dynamic>> Function(String, {Map<String, dynamic>? body}) api;
  final Future<void> Function() onChanged;
  const _DeliveryFinishPage({required this.order, required this.api, required this.onChanged});
  @override
  State<_DeliveryFinishPage> createState() => _DeliveryFinishPageState();
}

class _DeliveryFinishPageState extends State<_DeliveryFinishPage> {
  Uint8List? photo;
  bool busy = false;
  Future<void> takePhoto() async {
    final file = await ImagePicker().pickImage(source: ImageSource.camera, maxWidth: 1200, imageQuality: 55);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (bytes.length > 600 * 1024) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Photo is too large. Retake it with lower detail.'))); return; }
    setState(() => photo = bytes);
  }
  Future<void> finish({required bool success, String reason = ''}) async {
    setState(() => busy = true);
    try {
      await widget.api('/api/delivery/finish', body: {'orderId': widget.order['id'], 'success': success, 'reason': reason, if (photo != null) 'proofData': 'data:image/jpeg;base64,${base64Encode(photo!)}'});
      await widget.onChanged();
      if (mounted) Navigator.popUntil(context, (route) => route.isFirst);
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()))); }
    finally { if (mounted) setState(() => busy = false); }
  }
  Future<void> cancel() async {
    final reason = await Navigator.push<String>(context, MaterialPageRoute(builder: (_) => const _DeliveryFailurePage()));
    if (reason != null) await finish(success: false, reason: reason);
  }
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Delivery confirmation')), body: ListView(padding: const EdgeInsets.all(20), children: [
    Text('SKU: ${(widget.order['items'] as List? ?? []).map((e) => (e as Map)['sku']).join(', ')}', style: Theme.of(context).textTheme.titleLarge),
    Text('Receiver: ${widget.order['buyerName']}'), Text('Contact: ${widget.order['buyerPhone']}'), Text('Address: ${widget.order['address']}'), Text('Payment: ${widget.order['paymentMethod']}'),
    const SizedBox(height: 20), OutlinedButton.icon(onPressed: busy ? null : takePhoto, icon: const Icon(Icons.camera_alt), label: Text(photo == null ? 'Take delivery photo' : 'Retake delivery photo')),
    if (photo != null) Padding(padding: const EdgeInsets.only(top: 12), child: Image.memory(photo!, height: 220, fit: BoxFit.cover)),
    const SizedBox(height: 24), FilledButton(onPressed: busy || photo == null ? null : () => finish(success: true), child: Text(busy ? 'Saving…' : 'Delivery success')),
    TextButton(onPressed: busy ? null : cancel, child: const Text('Cancel delivery')),
  ]));
}

class _DeliveryFailurePage extends StatelessWidget {
  const _DeliveryFailurePage();
  static const reasons = [
    'Receiver could not be contacted',
    'Receiver answered but did not collect after waiting',
    'Receiver refused or could not pay',
    'Delivery vehicle or other technical issue',
    'Other',
  ];
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Cancel delivery')),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      Text('Choose a reason', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 12),
      ...reasons.map((reason) => Card(child: ListTile(title: Text(reason), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.pop(context, reason)))),
    ]),
  );
}
