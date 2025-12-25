import 'dart:io';

import 'package:flutter/material.dart';
import 'package:socket_io_client/socket_io_client.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {



  @override
  void initState() {
    super.initState();
    debugPrint("this is print statement");
    _connectSocket();
  }


  void _connectSocket(){

    debugPrint("this is socket function connect");
    Socket socket = io('http://10.0.2.2:3000',
        OptionBuilder()
            .setTransports(['websocket'])
            .disableAutoConnect()
            .setExtraHeaders({'foo': 'bar'})
            .build()
    );
    socket.connect();

    socket.onConnect((_){
      debugPrint("socket is connect successfully");


    });


    socket.onError((e){
      debugPrint("this is socket error state ${e}");

    });


    socket.on('notification', (data) {
      debugPrint('Notification received: $data');
      // You can trigger local notification here
    });



    socket.onDisconnect((_)=> debugPrint("socket disconnected"));
  }





  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Dashboard"),),

      body: Column(
        children: [
          SizedBox(
            height: 700,
            child: ListView.separated(
              itemCount: 3,
              itemBuilder: (_, i) {
                return reusableCardWidget(
                  title: "Expenses",
                );
              },
              shrinkWrap: true,
              separatorBuilder: (BuildContext context, int index) {

                return SizedBox(height: 16,);
              },
            ),
          ),

        ],
      ),


    );
  }
}



class reusableCardWidget extends StatefulWidget{



  String title;


    reusableCardWidget({super.key, required this.title});
  @override
  State<reusableCardWidget> createState() => _reusableCardWidgetState();
}

class _reusableCardWidgetState extends State<reusableCardWidget> {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32.0),
      child: Container(
        height: 200,
        width: 10,
        decoration: BoxDecoration(
          color: Colors.pinkAccent.withOpacity(0.2)
        ),
        child: Column(
          children: [
            Icon(Icons.abc),
            Text("${widget.title}")
          ],
        ),

      ),
    );
  }
}
