import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;


void main() => runApp(const ConversorApp());

class ConversorApp extends StatelessWidget {
  const ConversorApp({super.key});

  @override
  Widget build(BuildContext context) {
    final seed = const Color(0xFF7C3AED); // morado bonito
    return MaterialApp(
      title: 'Conversor de Unidades',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: seed, brightness: Brightness.light),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white.withOpacity(0.08),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: Colors.white.withOpacity(0.24)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: Colors.white.withOpacity(0.24)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(width: 2),
          ),
          labelStyle: TextStyle(color: Colors.white.withOpacity(0.9)),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            side: BorderSide(color: Colors.white.withOpacity(0.3)),
          ),
        ),
      ),
      home: const ConverterPage(),
    );
  }
}

enum Tipo { longitud, temperatura }

class ConverterPage extends StatefulWidget {
  const ConverterPage({super.key});
  @override
  State<ConverterPage> createState() => _ConverterPageState();
}

class _ConverterPageState extends State<ConverterPage>
    with SingleTickerProviderStateMixin {
  final TextEditingController _inputCtrl = TextEditingController();
  final TextEditingController _resultCtrl = TextEditingController();

  late final AnimationController _bgAnim =
      AnimationController(vsync: this, duration: const Duration(seconds: 10))
        ..repeat(reverse: true);

  Tipo _tipo = Tipo.longitud;

  static const List<String> _uLong = ['Metros', 'Centímetros', 'Kilómetros', 'Millas'];
  static const List<String> _uTemp = ['Celsius', 'Fahrenheit', 'Kelvin'];

  String? _uOrigen;
  String? _uDestino;

  @override
  void initState() {
    super.initState();
    _resetUnitsFor(_tipo);
  }

  @override
  void dispose() {
    _bgAnim.dispose();
    super.dispose();
  }

  void _resetUnitsFor(Tipo t) {
    final list = t == Tipo.longitud ? _uLong : _uTemp;
    setState(() {
      _uOrigen = list.first;
      _uDestino = list[1];
      _inputCtrl.text = '';
      _resultCtrl.text = '';
    });
  }

  List<String> get _currentUnits => _tipo == Tipo.longitud ? _uLong : _uTemp;

  void _swapUnits() {
    setState(() {
      final tmp = _uOrigen;
      _uOrigen = _uDestino;
      _uDestino = tmp;
    });
  }

  void _convertir() {
    final raw = _inputCtrl.text.trim().replaceAll(',', '.');
    if (raw.isEmpty) {
      _resultCtrl.text = 'Ingresa un valor.';
      return;
    }
    final value = double.tryParse(raw);
    if (value == null) {
      _resultCtrl.text = 'Valor inválido.';
      return;
    }
    if (_uOrigen == null || _uDestino == null) return;

    double result = _tipo == Tipo.longitud
        ? _convertLongitud(value, _uOrigen!, _uDestino!)
        : _convertTemperatura(value, _uOrigen!, _uDestino!);

    final formatted =
        (result % 1 == 0) ? result.toStringAsFixed(0) : result.toStringAsPrecision(8);
    _resultCtrl.text = '$formatted $_uDestino';
  }

  void _limpiar() {
    setState(() {
      _inputCtrl.clear();
      _resultCtrl.clear();
      _resetUnitsFor(_tipo);
    });
  }

  // ---------- Longitud (usa metros como pivote) ----------
  double _convertLongitud(double v, String from, String to) {
    double toMeters(String u, double x) {
      switch (u) {
        case 'Metros':
          return x;
        case 'Centímetros':
          return x / 100.0;
        case 'Kilómetros':
          return x * 1000.0;
        case 'Millas':
          return x * 1609.344;
        default:
          return x;
      }
    }

    double fromMeters(String u, double x) {
      switch (u) {
        case 'Metros':
          return x;
        case 'Centímetros':
          return x * 100.0;
        case 'Kilómetros':
          return x / 1000.0;
        case 'Millas':
          return x / 1609.344;
        default:
          return x;
      }
    }

    final inMeters = toMeters(from, v);
    return fromMeters(to, inMeters);
  }

  // ---------- Temperatura (usa °C como pivote) ----------
  double _convertTemperatura(double v, String from, String to) {
    double toC(String u, double x) {
      switch (u) {
        case 'Celsius':
          return x;
        case 'Fahrenheit':
          return (x - 32) * 5 / 9;
        case 'Kelvin':
          return x - 273.15;
        default:
          return x;
      }
    }

    double fromC(String u, double x) {
      switch (u) {
        case 'Celsius':
          return x;
        case 'Fahrenheit':
          return x * 9 / 5 + 32;
        case 'Kelvin':
          return x + 273.15;
        default:
          return x;
      }
    }

    final inC = toC(from, v);
    return fromC(to, inC);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      // Fondo con gradiente animado + blobs
      body: Stack(
        children: [
          AnimatedBuilder(
            animation: _bgAnim,
            builder: (context, _) {
              final t = _bgAnim.value;
              return Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      HSVColor.fromAHSV(1, 270 + 30 * sin(t * pi * 2), 0.75, 0.55).toColor(),
                      HSVColor.fromAHSV(1, 200 + 20 * cos(t * pi * 2), 0.85, 0.55).toColor(),
                      HSVColor.fromAHSV(1, 320 + 10 * sin(t * pi * 2), 0.70, 0.60).toColor(),
                    ],
                  ),
                ),
              );
            },
          ),
          // blobs suaves
          Positioned(
            left: -80,
            top: -60,
            child: _blob(220, Colors.white.withOpacity(0.08)),
          ),
          Positioned(
            right: -60,
            bottom: -40,
            child: _blob(180, Colors.white.withOpacity(0.06)),
          ),

          // Contenido
          Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: _GlassCard(
                  child: Padding(
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _GradientTitle(text: 'Conversor de Unidades'),
                        const SizedBox(height: 6),
                        Text(
                          'Equipo 4',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.85),
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                        const SizedBox(height: 22),

                        // Tipo con SegmentedButton
                        Align(
                          alignment: Alignment.centerLeft,
                          child: SegmentedButton<Tipo>(
                            style: ButtonStyle(
                              backgroundColor: WidgetStatePropertyAll(
                                Colors.white.withOpacity(0.06),
                              ),
                            ),
                            segments: const [
                              ButtonSegment(value: Tipo.longitud, label: Text('Longitud'), icon: Icon(Icons.straighten)),
                              ButtonSegment(value: Tipo.temperatura, label: Text('Temperatura'), icon: Icon(Icons.thermostat)),
                            ],
                            selected: <Tipo>{_tipo},
                            onSelectionChanged: (s) {
                              setState(() => _tipo = s.first);
                              _resetUnitsFor(_tipo);
                            },
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Input
                        TextField(
                          controller: _inputCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          style: const TextStyle(color: Colors.white),
                          decoration: const InputDecoration(
                            labelText: 'Valor a convertir',
                            prefixIcon: Icon(Icons.edit, color: Colors.white70),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Unidades + swap
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                value: _uOrigen,
                                dropdownColor: scheme.surface.withOpacity(0.95),
                                items: _currentUnits
                                    .map((u) => DropdownMenuItem(value: u, child: Text(u)))
                                    .toList(),
                                onChanged: (v) => setState(() => _uOrigen = v),
                                decoration: const InputDecoration(
                                  labelText: 'Unidad de origen',
                                  prefixIcon: Icon(Icons.upload, color: Colors.white70),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            _SwapButton(onTap: _swapUnits),
                            const SizedBox(width: 10),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                value: _uDestino,
                                dropdownColor: scheme.surface.withOpacity(0.95),
                                items: _currentUnits
                                    .map((u) => DropdownMenuItem(value: u, child: Text(u)))
                                    .toList(),
                                onChanged: (v) => setState(() => _uDestino = v),
                                decoration: const InputDecoration(
                                  labelText: 'Unidad de destino',
                                  prefixIcon: Icon(Icons.download, color: Colors.white70),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),

                        // Botones
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: _convertir,
                                icon: const Icon(Icons.auto_mode),
                                label: const Text('Convertir'),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _limpiar,
                                icon: const Icon(Icons.cleaning_services),
                                label: const Text('Limpiar'),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Resultado
                        TextField(
                          controller: _resultCtrl,
                          readOnly: true,
                          style: const TextStyle(color: Colors.white),
                          decoration: InputDecoration(
                            labelText: 'Resultado',
                            prefixIcon: const Icon(Icons.check_circle, color: Colors.white70),
                            suffixIcon: IconButton(
                              tooltip: 'Copiar',
                              onPressed: () {
                                final txt = _resultCtrl.text;
                                if (txt.isEmpty) return;
                                Clipboard.setData(ClipboardData(text: txt));
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Resultado copiado')),
                                );
                              },
                              icon: const Icon(Icons.copy),
                              color: Colors.white70,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // pequeño blob circular con blur
  Widget _blob(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration:
          BoxDecoration(color: color, shape: BoxShape.circle, boxShadow: [
        BoxShadow(color: color, blurRadius: 60, spreadRadius: 20),
      ]),
    );
  }
}

// ---------- Widgets de estilo ----------

class _GlassCard extends StatelessWidget {
  final Widget child;
  const _GlassCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.08),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: Colors.white.withOpacity(0.22)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.25),
                blurRadius: 40,
                spreadRadius: 2,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}

class _GradientTitle extends StatelessWidget {
  final String text;
  const _GradientTitle({required this.text});

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      shaderCallback: (r) => const LinearGradient(
        colors: [Color(0xFFB794F4), Color(0xFF60A5FA), Color(0xFFF472B6)],
      ).createShader(r),
      child: const Text(
        'Conversor de Unidades',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 34,
          fontWeight: FontWeight.w800,
          color: Colors.white, // será enmascarado por el shader
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}

class _SwapButton extends StatefulWidget {
  final VoidCallback onTap;
  const _SwapButton({required this.onTap});

  @override
  State<_SwapButton> createState() => _SwapButtonState();
}

class _SwapButtonState extends State<_SwapButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 320));

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTapDown: (_) => _c.forward(),
        onTapCancel: () => _c.reverse(),
        onTapUp: (_) {
          _c.reverse();
          widget.onTap();
        },
        child: ScaleTransition(
          scale: Tween(begin: 1.0, end: 0.92).animate(
            CurvedAnimation(parent: _c, curve: Curves.easeOutBack),
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withOpacity(0.28)),
              color: Colors.white.withOpacity(0.06),
            ),
            child: const Padding(
              padding: EdgeInsets.all(12),
              child: Icon(Icons.swap_horiz, color: Colors.white70, size: 28),
            ),
          ),
        ),
      ),
    );
  }
}
