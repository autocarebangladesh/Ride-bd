import 'package:flutter/material.dart';
import 'package:ridebd_core/ridebd_core.dart';

class AdminApp extends StatelessWidget {
  const AdminApp({super.key,this.startupError});
  final Object? startupError;
  @override
  Widget build(BuildContext context)=>MaterialApp(debugShowCheckedModeBanner:false,title:'Ride BD Admin',theme:RideBdCore.theme(accent:const Color(0xFF6B45C8)),home:startupError==null?const RideBdAuthGate(requiredRole:'admin',child:AdminHome()):Scaffold(body:Center(child:Text('Configuration error: $startupError'))));
}
class AdminHome extends StatefulWidget { const AdminHome({super.key}); @override State<AdminHome> createState()=>_AdminHomeState(); }
class _AdminHomeState extends State<AdminHome>{
  bool loading=true, maintenance=false;
  double commission=10;
  Map<String,int> counts={};
  String notice='';
  @override void initState(){super.initState();refresh();}
  Future<void> refresh() async{
    setState(()=>loading=true);
    try{
      final db=RideBdCore.db;
      final control=await db.from('rbd_app_settings').select('setting_value').eq('setting_key','app_control').maybeSingle();
      final fee=await db.from('rbd_app_settings').select('setting_value').eq('setting_key','commission_percent').maybeSingle();
      final rides=await db.from('rbd_rides').select('id,status');
      final drivers=await db.from('rbd_profiles').select('id').eq('role','rider');
      final customers=await db.from('rbd_profiles').select('id').eq('role','customer');
      final value=Map<String,dynamic>.from((control?['setting_value'] as Map?)??{});
      final commissionValue=Map<String,dynamic>.from((fee?['setting_value'] as Map?)??{});
      setState(() { maintenance=value['maintenance_mode']==true; commission=(commissionValue['value'] as num?)?.toDouble()??10; counts={'rides':rides.length,'drivers':drivers.length,'customers':customers.length}; });
    }catch(e){setState(()=>notice='ডেটা লোড হয়নি: $e');}
    finally{if(mounted)setState(()=>loading=false);}
  }
  Future<void> saveControls() async{
    try{
      final db=RideBdCore.db;
      final old=await db.from('rbd_app_settings').select('setting_value').eq('setting_key','app_control').maybeSingle();
      final value=Map<String,dynamic>.from((old?['setting_value'] as Map?)??{});
      value['maintenance_mode']=maintenance;
      await db.from('rbd_app_settings').update({'setting_value':value}).eq('setting_key','app_control');
      await db.from('rbd_app_settings').update({'setting_value':{'value':commission}}).eq('setting_key','commission_percent');
      setState(()=>notice='সেটিংস সংরক্ষণ হয়েছে');
    }catch(e){setState(()=>notice='সংরক্ষণ হয়নি: $e');}
  }
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const RideBdHeader(title:'Ride BD Admin',subtitle:'Control Center',icon:Icons.admin_panel_settings),actions:[IconButton(onPressed:refresh,icon:const Icon(Icons.refresh))]),body:loading?const Center(child:CircularProgressIndicator()):ListView(padding:const EdgeInsets.all(16),children:[
    Container(padding:const EdgeInsets.all(20),decoration:BoxDecoration(gradient:const LinearGradient(colors:[Color(0xFF452080),Color(0xFF287DEB)]),borderRadius:BorderRadius.circular(24)),child:const Text('Ride BD Operations Dashboard',style:TextStyle(color:Colors.white,fontSize:22,fontWeight:FontWeight.w800))),
    const SizedBox(height:14),
    GridView.count(shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),crossAxisCount:2,childAspectRatio:1.5,children:[
      RideBdMetric(label:'মোট রাইড',value:'${counts['rides']??0}',icon:Icons.route),
      RideBdMetric(label:'ড্রাইভার',value:'${counts['drivers']??0}',icon:Icons.two_wheeler,tint:Colors.green),
      RideBdMetric(label:'যাত্রী',value:'${counts['customers']??0}',icon:Icons.people),
      RideBdMetric(label:'কমিশন',value:'${commission.toStringAsFixed(0)}%',icon:Icons.percent,tint:Colors.deepPurple),
    ]),
    Card(child:Padding(padding:const EdgeInsets.all(18),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      const Text('অ্যাপ নিয়ন্ত্রণ',style:TextStyle(fontSize:18,fontWeight:FontWeight.w800)),
      SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('Maintenance Mode'),subtitle:const Text('চালু করলে নতুন বুকিং বন্ধ হবে'),value:maintenance,onChanged:(v)=>setState(()=>maintenance=v)),
      const Divider(),Text('Admin Commission: ${commission.toStringAsFixed(0)}%'),
      Slider(value:commission,min:0,max:30,divisions:30,label:'${commission.toStringAsFixed(0)}%',onChanged:(v)=>setState(()=>commission=v)),
      FilledButton.icon(onPressed:saveControls,icon:const Icon(Icons.save),label:const Text('সেটিংস সংরক্ষণ')),
    ]))),
    if(notice.isNotEmpty) Padding(padding:const EdgeInsets.all(12),child:Text(notice)),
  ]));
}
