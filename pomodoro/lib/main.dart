import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

void main() {
  runApp(const MainApp());
}

class Usuario{
  String nombre;
  int ciclosCompletados;
  DateTime? fechaUltimoCiclo;

  Usuario({
    this.nombre = 'Usuario',
    this.ciclosCompletados = 0,
    this.fechaUltimoCiclo,
  });

  void cambiarNombre(String userName){
    nombre = userName;
  }
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context){
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: PomodoroScreen(),
    );
  }
}

class PomodoroScreen extends StatefulWidget{
  const PomodoroScreen({super.key});

  @override
  State<PomodoroScreen> createState() => _PomodoroScreenState();
}

class _PomodoroScreenState extends State<PomodoroScreen> {
  Timer? _timer;
  int _factorDeCiclo = 5;
  late int _segundosRestantes;
  bool _tiempoCorriendo = false;
  bool _tiempoTrabajo = true;
  bool _fechasIguales = false;
  Usuario _usuario = Usuario();
  late DateTime _horaInicio;
  late DateTime _horaFin;
  late Duration _comprobacionSeg;
  final DateTime _fechaActual = DateTime.now();
  final Color _colorTrabajo = Color.fromARGB(255, 255, 255, 1);
  final Color _colorTrabajoText = Colors.black87;
  final Color _colorDescanso = Color(0xFF2C687B);
  final Color _colorDescansoText = Colors.white;
  final Color _colorAjustesText = Colors.blueGrey;

  @override
  initState() {
    super.initState();
    _mostrarNotificaciones();
    _cargarDatosUsuario();
    _segundosRestantes = _factorDeCiclo * 60;
    _comprobacionSeg = Duration(seconds: _segundosRestantes);
    _horaInicio = DateTime.now();
    _horaFin = DateTime.now();
  }

  Future<void> _mostrarNotificaciones() async{
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/launcher_icons');

    const InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
    );

    await flutterLocalNotificationsPlugin.initialize(settings: initializationSettings);

    final AndroidFlutterLocalNotificationsPlugin? androidPlugin = 
        flutterLocalNotificationsPlugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

    // Llamar a la interfaz de android para solicitar permisos
    if(androidPlugin != null){
      await androidPlugin.requestNotificationsPermission();
    } 
  }

  Future<void> _enviarNotificacion(String titulo, String cuerpo) async {
    // Detalles para android
    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'pomodoro_canal_id',
      'Alertas de Pomodoro',
      channelDescription: 'Notificaciones para los ciclos de trabajo y descanso',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
    );

    const NotificationDetails plataformDetails = NotificationDetails(android: androidDetails);

    await flutterLocalNotificationsPlugin.show(
      id: 0,
      title: titulo,
      body: cuerpo,
      notificationDetails: plataformDetails
    );
  }

  Future<void> _guardarDatosUsuario() async{
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString('nombre_usuario', _usuario.nombre);
    await prefs.setInt('ciclos_completados', _usuario.ciclosCompletados);
    await prefs.setString('fecha_Ciclo', _usuario.fechaUltimoCiclo?.toIso8601String() ?? '');
  } 

  Future<void> _cargarDatosUsuario() async{
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? nombre = prefs.getString('nombre_usuario');
    final int? ciclos = prefs.getInt('ciclos_completados');
    final String? fechaCicloStr = prefs.getString('fecha_Ciclo');
    final DateTime? fechaCiclo = fechaCicloStr != null && fechaCicloStr.isNotEmpty
      ? DateTime.parse(fechaCicloStr)
      : null;

    if(nombre != null){
      setState(() {
        _usuario.cambiarNombre(nombre);
      });
    }
    if(fechaCiclo != null){
      setState(() {
        _usuario.fechaUltimoCiclo = fechaCiclo;
        _fechasIguales = _usuario.fechaUltimoCiclo!.day == _fechaActual.day &&
          _usuario.fechaUltimoCiclo!.month == _fechaActual.month &&
          _usuario.fechaUltimoCiclo!.year == _fechaActual.year;
        if(_fechasIguales == true){
          if(ciclos != null){
            _usuario.ciclosCompletados = ciclos;
          }
        }
      });
    } 
  }

  String _formatearTiempo(){
    int minutos = _segundosRestantes ~/ 60;
    int segundos = _segundosRestantes % 60;

    String minutosStr = minutos.toString().padLeft(2, '0');
    String segundosStr = segundos.toString().padLeft(2, '0');
    return '$minutosStr:$segundosStr';
  }

  void _configurarCuenta(){
    _horaInicio = DateTime.now();
    _horaFin = _horaInicio.add(Duration(seconds: (_segundosRestantes + 2)));
    _comprobacionSeg = Duration(seconds: _segundosRestantes);
  }

  void _presionarPausa(){
    if(_tiempoCorriendo){
      _timer?.cancel();
      setState((){
        _tiempoCorriendo = false;
      });
    } else{
      setState((){
        _tiempoCorriendo = true;
        _configurarCuenta();
      });

      _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        setState((){
          _comprobacionSeg = _horaFin.difference(DateTime.now());
        });

        if(_comprobacionSeg.inSeconds > 0){
          if(_segundosRestantes > _comprobacionSeg.inSeconds){
            setState((){
              _segundosRestantes = _comprobacionSeg.inSeconds;
            });
          }
        }else{
          setState((){
            _segundosRestantes = 0;
          });
        }

        if (_segundosRestantes == 0 && _tiempoTrabajo) {
          _enviarNotificacion('¡Buen trabajo!', 'Te mereces un descanso de ${(_factorDeCiclo * 12)~/60} minutos.');
          setState((){
            _tiempoTrabajo = false;
            _segundosRestantes = _factorDeCiclo * 12; // Tiempo de descanso
            _usuario.ciclosCompletados++;
            _usuario.fechaUltimoCiclo = _fechaActual;
          });
          _configurarCuenta();
          _guardarDatosUsuario();
        } else if (_segundosRestantes == 0 && !_tiempoTrabajo){
          _enviarNotificacion('¡Hora de chambear!', 'Vuelve a trabajar por $_factorDeCiclo minutos.');
          setState((){
            _tiempoTrabajo = true;
            _segundosRestantes = _factorDeCiclo * 60; // Tiempo de trabajo
          });
          _configurarCuenta();
        } else {
          setState(() {
            _segundosRestantes--;
          });
        }
      });
    }
  }

  void _presionarReiniciar(){
    if(_segundosRestantes != _factorDeCiclo * 60){
      _timer?.cancel();
      setState((){
        _tiempoCorriendo = false;
        _segundosRestantes = _factorDeCiclo * 60;
        _tiempoTrabajo = true;
      });
    }else{
      return;
    }
  }

  void _cambiarDuracion(){
    showDialog(
      context: context, 
      barrierDismissible: false,
      builder: (BuildContext context){
        return AlertDialog(
          title: Text('Elige el tiempo que durara el ciclo de trabajo.\n¡Atencion el cambio reinciara el tiempo de trabajo!', style: TextStyle(color: _colorAjustesText)),
          actions: [
            TextButton(
              onPressed: () => {
                setState(() {
                  _factorDeCiclo = 15;
                }),
                _presionarReiniciar(),
                Navigator.of(context).pop()
              }, 
              child: Text('Mini jitomate (15 min)', style: TextStyle(color: _colorAjustesText))
            ),
            TextButton(
              onPressed: () => {
                setState(() {
                  _factorDeCiclo = 25;
                }),
                _presionarReiniciar(),
                Navigator.of(context).pop()
              }, 
              child: Text('Jitomate promedio (25 min)', style: TextStyle(color: _colorAjustesText))
            ),
            TextButton(
              onPressed: () => {
                setState(() {
                  _factorDeCiclo = 50;
                }),
                _presionarReiniciar(),
                Navigator.of(context).pop()
              }, 
              child: Text('Mega jitomate (50 min)', style: TextStyle(color: _colorAjustesText))
            ),
            TextButton(
              child: Icon(Icons.cancel, color: Colors.redAccent),
              onPressed: () => {
                Navigator.of(context).pop()
              }
            ),
          ],
        );
      }
    );
  }

  void _cambiarNombre(){
    TextEditingController nombreController = TextEditingController(text: _usuario.nombre);

    showDialog(
      context: context, 
      barrierDismissible: false,
      builder: (BuildContext context){
        return AlertDialog(
          title: const Text('Editar nombre de usuario'),
          content: TextField(
            controller: nombreController,
            decoration: const InputDecoration(hintText: 'Escribe un nuevo nombre de usuario'),
          ),
          actions: [
            TextButton(
              child: Icon(Icons.cancel, color: Colors.redAccent),
              onPressed: () => {
                Navigator.of(context).pop()
              }
            ),
            TextButton(
              child: Icon(Icons.save),
              onPressed: () => {
                if(nombreController.text.isNotEmpty){
                  setState((){
                    _usuario.cambiarNombre(nombreController.text.toString());
                  }),
                  _guardarDatosUsuario(),
                },
                Navigator.of(context).pop()
              })
          ],
        );
      });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _tiempoTrabajo ? _colorTrabajo : _colorDescanso,
      body: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              //Debug
              /*Text('${_comprobacionSeg.inSeconds}'),
              Text('${_horaInicio.hour}:${_horaInicio.minute}:${_horaInicio.second}'),
              Text('${_horaFin.hour}:${_horaFin.minute}:${_horaFin.second}'),*/

              Padding(
                padding: EdgeInsets.all(16.0),
                child: Text(
                  'Temporizador pomodoro', 
                  style: TextStyle(
                    fontSize: 24, 
                    fontWeight:FontWeight.bold, 
                    color: _tiempoTrabajo ? _colorTrabajoText : _colorDescansoText,
                  )
                )
              ),

              Padding(
                padding: EdgeInsets.all(16.0),
                child: Text(
                  'Bienvenido, ${_usuario.nombre}', 
                  style: TextStyle(
                    fontSize: 24, 
                    fontWeight:FontWeight.bold, 
                    color: _tiempoTrabajo ? _colorTrabajoText : _colorDescansoText,
                  )
                )
              ),

              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Image.asset(
                      'assets/img/pomodoro_img2.png',
                      width: 200,
                      height: 200,
                    ),
                    Positioned(
                      top: 85,
                      child: Text(
                        _formatearTiempo(), 
                        style: TextStyle(
                          fontSize: 48, 
                          fontWeight:FontWeight.bold,
                          color: _tiempoTrabajo ? _colorTrabajoText : _colorDescansoText,
                        )
                      ),
                    )    
                  ]
                ),
              ),
                
              OverflowBar(
                children: [
                  ElevatedButton(
                    onPressed: (){_presionarPausa();},
                    child: _tiempoCorriendo
                    ? const Icon(Icons.pause, color: Colors.grey)
                    : const Icon(Icons.play_arrow, color: Colors.green),
                  ),
                  ElevatedButton(
                    onPressed: (){_presionarReiniciar();},
                    child: Icon(Icons.stop, color: Colors.redAccent)
                  ),
                  ElevatedButton(
                    onPressed: (){_cambiarDuracion();}, 
                    child: Icon(Icons.settings, color: _colorAjustesText)
                  ),
                  ElevatedButton(
                    onPressed: (){_cambiarNombre();},
                    child: Icon(Icons.edit, color: _colorTrabajoText,)
                  )
                ],
              ),

              Padding(
                padding: EdgeInsets.all(16.0),
                child: Text(
                  'Haz terminado ${_usuario.ciclosCompletados} jitomates', 
                  style: TextStyle(
                    fontSize: 24, 
                    fontWeight:FontWeight.bold, 
                    color: _tiempoTrabajo ? _colorTrabajoText : _colorDescansoText,
                  )
                )
              ),

              Padding(
                padding: EdgeInsets.all(16.0),
                child: Text(
                  'Ultimo ciclo ${_usuario.fechaUltimoCiclo != null ? "${_usuario.fechaUltimoCiclo!.day}/${_usuario.fechaUltimoCiclo!.month}/${_usuario.fechaUltimoCiclo!.year}" : "N/A"}', 
                  style: TextStyle(
                    fontSize: 24, 
                    fontWeight:FontWeight.bold, 
                    color: _tiempoTrabajo ? _colorTrabajoText : _colorDescansoText,
                  )
                )
              ),
            ],
          )
        ],
      )
    );
  }
}
