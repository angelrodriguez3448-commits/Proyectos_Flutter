import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const MyApp());
}

class Tarea{
  String nombre;
  String descripcion;
  bool estado;

  Tarea({
    required this.nombre,
    required this.descripcion,
    this.estado = false,
  });

  Map<String, dynamic> tareaToMap(){
  return{
      'nombre': nombre,
      'descripcion': descripcion,
      'estado': estado,
    };
  }

  factory Tarea.fromMap(Map<String, dynamic> map){
    return Tarea(
      descripcion: map['nombre'] ?? '',
      nombre: map['descripcion'] ?? '',
      estado: map['estado'] ?? false,
    );
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Demo',
      theme: ThemeData(
        colorScheme: .fromSeed(seedColor: Colors.deepPurple),
      ),
      home: const MyHomePage(title: 'Flutter Demo Home Page'),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});

  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  List<Tarea> misTareas = [];

  void _irAFormulario() async{
    final Tarea? nuevaTarea = await Navigator.push(
      context, 
      MaterialPageRoute(builder: (context) => const PantallaFormulario()),
    );
    if(nuevaTarea != null){
      setState((){
        misTareas.add(nuevaTarea);
      });
      _guardarTareas();
    }
  }

  Future<void> _guardarTareas() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();      List<String> listaJsonTareas = misTareas.map((tarea) => jsonEncode(tarea.tareaToMap())).toList();
    await prefs.setStringList('lista_tareas', listaJsonTareas);
  }

  Future<void> _cargarTareas() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final List<String>? listaJsonTareas = prefs.getStringList('lista_tareas');
    if(listaJsonTareas != null){
      setState((){
        misTareas = listaJsonTareas.map((item) {
          Map<String, dynamic> mapa = jsonDecode(item);
          return Tarea.fromMap(mapa);
        }).toList();
      });
    }
  }

  @override
  void initState(){
    super.initState();
    _cargarTareas();
  }

  @override
  Widget build(BuildContext context){
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tareas'),
        backgroundColor: Colors.deepPurple,
      ),
      body: Column(
        children:[
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              'Tareas completadas: ${misTareas.where((tarea)  => tarea.estado).length}',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
          ),

          Expanded(
            child: ListView.builder(
              itemCount: misTareas.length,
              itemBuilder: (context, index){
                final tareaActual = misTareas[index];

                return Dismissible(
                  key: Key(tareaActual.nombre + index.toString()),

                  background: Container(
                    color: Colors.red,
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 20),
                    child: const Icon(Icons.delete, color: Colors.white),
                  ),

                  direction: DismissDirection.endToStart,

                  onDismissed: (direction){
                    setState((){
                      misTareas.removeAt(index);
                    });
                    _guardarTareas();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('${tareaActual.nombre} eliminada')
                      ),
                    );
                  },

                  child: CheckboxListTile(
                    title: Text(misTareas[index].nombre),
                    subtitle: Text(misTareas[index].descripcion),
                    value: misTareas[index].estado, 
                    onChanged: (bool? nuevoValor){
                      setState((){
                        misTareas[index].estado = nuevoValor ?? false;
                      });
                      _guardarTareas();
                    },
                  ),
                );
              },
            ),
          ),
          FloatingActionButton(
            onPressed: () {_irAFormulario();},
            backgroundColor: Colors.deepPurple[50],
            foregroundColor: Colors.deepPurple, 
            child: const Icon(Icons.add)
          ),
        ],
      )
    ); 
  }

}

class PantallaFormulario extends StatefulWidget {
  const PantallaFormulario({super.key});

  @override
  State<PantallaFormulario> createState() => _PantallaFormularioState();
}

class _PantallaFormularioState extends State<PantallaFormulario>{
  final _nombreController = TextEditingController();
  final _descripcionController = TextEditingController();

  @override
  Widget build(BuildContext context){
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nueva Tarea'),
        backgroundColor: Colors.deepPurple,
      ),
      body: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _nombreController,
                    decoration: const InputDecoration(labelText: 'Nueva tarea', border: OutlineInputBorder()),
                  )
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _descripcionController,
                    decoration: const InputDecoration(labelText: 'Descripcion', border: OutlineInputBorder()),
                  )
                ),
                const SizedBox(width: 12),
                ElevatedButton(
                  onPressed: (){
                    if(_nombreController.text.isNotEmpty && _descripcionController.text.isNotEmpty){
                      Navigator.pop(
                        context,
                        Tarea(
                          nombre: _nombreController.text,
                          descripcion: _descripcionController.text
                        )
                      );
                    }                 
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.deepPurple[50],
                    foregroundColor: Colors.deepPurple,
                    padding: const EdgeInsets.all(16)
                  ),
                  child: const Icon(Icons.add),
                ),
              ],
            )
          )
    );
  }

  @override
  void dispose(){
    _nombreController.dispose();
    _descripcionController.dispose();
    super.dispose();
  }
}