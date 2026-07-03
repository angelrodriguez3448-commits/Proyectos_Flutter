import 'package:flutter/material.dart';

void main() {
  runApp(const MainApp());
}

class Tarjeta {
  int idPar;
  final String imagen;
  bool estaVolteada;
  bool estaEmparejada;

  Tarjeta({
    required this.idPar,
    required this.imagen,
    this.estaVolteada = false,
    this.estaEmparejada = false
  });
}

class Tablero{
  List<Tarjeta> tarjetas;

  Tablero({required this.tarjetas});

  void duplicarTarjetas(){
    int numTarjetas = tarjetas.length;
    for (int i = 0; i < numTarjetas; i++){
      tarjetas.add(Tarjeta(idPar: tarjetas[i].idPar, imagen: tarjetas[i].imagen));
    }
  }

  void mezclarTarjetas(){
    tarjetas.shuffle();
  }
}

class MainApp extends StatefulWidget {
  const MainApp({super.key});

  @override
  State<MainApp> createState() => _MainAppState();
}

class _MainAppState extends State<MainApp> {

  late Tablero miTablero;

  late int tarjetaVolteadaIndex;

  late bool bloqueado;

  late int paresEncontrados;

  late int totalPares;

  void _iniciarJuego(){
    miTablero = Tablero(tarjetas: [
      Tarjeta(idPar: 1, imagen: 'assets/images/C_logo.png'),
      Tarjeta(idPar: 2, imagen: 'assets/images/C++_logo.png'),
      Tarjeta(idPar: 3, imagen: 'assets/images/dart_logo.png'),
      Tarjeta(idPar: 4, imagen: 'assets/images/go_logo.png'),
      Tarjeta(idPar: 5, imagen: 'assets/images/java_logo.png'),
      Tarjeta(idPar: 6, imagen: 'assets/images/javascript_logo.png'),
      Tarjeta(idPar: 7, imagen: 'assets/images/python_logo.png'),
      Tarjeta(idPar: 8, imagen: 'assets/images/rust_logo.png'),
      Tarjeta(idPar: 9, imagen: 'assets/images/swift_logo.png'),
    ]);
    totalPares = miTablero.tarjetas.length;
    miTablero.duplicarTarjetas();
    miTablero.mezclarTarjetas();
    tarjetaVolteadaIndex = -1;
    bloqueado = false;
    paresEncontrados = 0;
  }

  @override
  void initState(){
    super.initState();
    _iniciarJuego();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(
          title: Text('Pares encontrados: $paresEncontrados'),
          titleTextStyle: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        body: Center(
          
          child: GridView.builder(
            itemCount: miTablero.tarjetas.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
            ),
            itemBuilder: ((context, index) {
              Tarjeta tarjeta = miTablero.tarjetas[index];

              return GestureDetector(
                onTap: () async {
                  if(bloqueado){
                    return;
                  }

                  if (tarjetaVolteadaIndex == -1) {
                    setState((){
                      tarjetaVolteadaIndex = index;
                      miTablero.tarjetas[tarjetaVolteadaIndex].estaVolteada = true;
                    });
                  }else{
                    setState((){
                      miTablero.tarjetas[index].estaVolteada = true;
                    });

                    bloqueado = true;

                    if(tarjeta.idPar == miTablero.tarjetas[tarjetaVolteadaIndex].idPar && tarjetaVolteadaIndex != index){
                      setState((){
                        miTablero.tarjetas[index].estaEmparejada = true;
                        miTablero.tarjetas[tarjetaVolteadaIndex].estaEmparejada = true;
                        tarjetaVolteadaIndex = -1;
                        paresEncontrados++;
                        bloqueado = false;
                      });
                      if(paresEncontrados == totalPares){
                        showDialog(
                          context: context,
                          barrierDismissible: false, 
                          builder: (BuildContext context){
                            return AlertDialog(
                              title: const Text('Felicidades! 🎉'),
                              content: Text('Has encontrado los $totalPares pares'),
                              actions: [
                                TextButton(
                                  onPressed: (){
                                    Navigator.of(context).pop();
                                    setState(() {
                                      _iniciarJuego();
                                    });
                                  }, 
                                  child: const Text('Jugar de nuevo 🔄'))
                              ],
                            );
                          }
                        );
                      }
                    }else{
                      await Future.delayed(const Duration(seconds: 1), (){
                        setState((){
                          miTablero.tarjetas[index].estaVolteada = false;
                          miTablero.tarjetas[tarjetaVolteadaIndex].estaVolteada = false;
                          tarjetaVolteadaIndex = -1;
                          bloqueado = false;
                        });
                      }); 
                    }
                  } 
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.blueAccent,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: (tarjeta.estaVolteada || tarjeta.estaEmparejada) ?
                    Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Image.asset(tarjeta.imagen),
                    )
                  :
                    const Center(
                      child: Icon(
                        Icons.help_outline,
                        color: Colors.white,
                        size: 48,
                      ),
                    )
                )
              );
            }),
          ),
        ),
      ),
    );
  }
}
