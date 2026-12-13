import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

class RideBdAdBanner extends StatefulWidget {
  const RideBdAdBanner({super.key, required this.audience});
  final String audience;
  @override
  State<RideBdAdBanner> createState() => _RideBdAdBannerState();
}
class _RideBdAdBannerState extends State<RideBdAdBanner> {
  Map<String,dynamic>? ad;
  @override
  void initState(){super.initState();load();}
  Future<void> load() async {
    try {
      final now=DateTime.now().toUtc().toIso8601String();
      final rows=await Supabase.instance.client.from('rbd_ad_campaigns')
        .select('id,sponsor_name,title,description,image_url,target_url')
        .eq('is_active',true).inFilter('audience',[widget.audience,'both'])
        .lte('starts_at',now).gt('ends_at',now).order('created_at',ascending:false).limit(1);
      if(rows.isNotEmpty && mounted){
        setState(()=>ad=Map<String,dynamic>.from(rows.first));
        await Supabase.instance.client.rpc('rbd_record_ad_event_v1',params:{'p_ad_id':ad!['id'],'p_event':'impression'});
      }
    } catch (_) {}
  }
  Future<void> openAd() async {
    final item=ad;if(item==null)return;
    try {
      await Supabase.instance.client.rpc('rbd_record_ad_event_v1',params:{'p_ad_id':item['id'],'p_event':'click'});
      final uri=Uri.tryParse(item['target_url']?.toString()??'');
      if(uri!=null && (uri.scheme=='https'||uri.scheme=='http')) await launchUrl(uri,mode:LaunchMode.externalApplication);
    } catch (_) {}
  }
  @override
  Widget build(BuildContext context){
    final item=ad;if(item==null)return const SizedBox.shrink();
    final image=item['image_url']?.toString()??'';
    return Card(clipBehavior:Clip.antiAlias,child:InkWell(onTap:openAd,child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      if(image.startsWith('https://')) Image.network(image,width:double.infinity,height:108,fit:BoxFit.cover,errorBuilder:(_,__,___)=>const SizedBox.shrink()),
      Padding(padding:const EdgeInsets.all(13),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Row(children:[const Text('SPONSORED',style:TextStyle(fontSize:10,fontWeight:FontWeight.w900,color:Colors.blueGrey)),const Spacer(),Text(item['sponsor_name']?.toString()??'Sponsor',style:const TextStyle(fontSize:11,color:Colors.blueGrey))]),
        const SizedBox(height:5),Text(item['title']?.toString()??'',style:const TextStyle(fontWeight:FontWeight.w900,fontSize:15)),
        if((item['description']?.toString()??'').isNotEmpty) Text(item['description'].toString(),maxLines:2,overflow:TextOverflow.ellipsis),
        const SizedBox(height:4),const Text('বিস্তারিত দেখুন  ›',style:TextStyle(fontWeight:FontWeight.w800,color:Color(0xFF155EEF))),
      ]))
    ])));
  }
}

class RideBdAdminAdsPanel extends StatefulWidget {
  const RideBdAdminAdsPanel({super.key});
  @override
  State<RideBdAdminAdsPanel> createState()=>_RideBdAdminAdsPanelState();
}
class _RideBdAdminAdsPanelState extends State<RideBdAdminAdsPanel>{
  final sponsor=TextEditingController(),title=TextEditingController(),description=TextEditingController(),imageUrl=TextEditingController(),targetUrl=TextEditingController(),amount=TextEditingController();
  String audience='both',packageName='monthly_banner',placement='home_banner',payment='pending',message='';
  bool active=false,saving=false;
  List<Map<String,dynamic>> ads=[];
  @override void initState(){super.initState();load();}
  @override void dispose(){sponsor.dispose();title.dispose();description.dispose();imageUrl.dispose();targetUrl.dispose();amount.dispose();super.dispose();}
  Future<void> load() async{
    try{final rows=await Supabase.instance.client.from('rbd_ad_campaigns').select('*').order('created_at',ascending:false).limit(100);if(mounted)setState(()=>ads=rows.map((e)=>Map<String,dynamic>.from(e)).toList());}
    catch(e){if(mounted)setState(()=>message='বিজ্ঞাপন লোড হয়নি: '+e.toString());}
  }
  Future<void> save() async{
    final price=double.tryParse(amount.text.trim())??0;final img=imageUrl.text.trim();final url=targetUrl.text.trim();
    if(sponsor.text.trim().isEmpty||title.text.trim().isEmpty||price<0||(img.isNotEmpty&&!img.startsWith('https://'))||(url.isNotEmpty&&!url.startsWith('https://')&&!url.startsWith('http://'))){setState(()=>message='স্পন্সর, শিরোনাম, সঠিক টাকা ও HTTPS লিংক দিন।');return;}
    setState(()=>saving=true);
    try{
      final now=DateTime.now().toUtc();
      await Supabase.instance.client.from('rbd_ad_campaigns').insert({
        'sponsor_name':sponsor.text.trim(),'title':title.text.trim(),'description':description.text.trim().isEmpty?null:description.text.trim(),
        'image_url':img.isEmpty?null:img,'target_url':url.isEmpty?null:url,'audience':audience,'package_name':packageName,'placement':placement,
        'contract_amount':price,'payment_status':payment,'starts_at':now.toIso8601String(),'ends_at':now.add(const Duration(days:30)).toIso8601String(),
        'is_active':active,'created_by':Supabase.instance.client.auth.currentUser?.id
      });
      sponsor.clear();title.clear();description.clear();imageUrl.clear();targetUrl.clear();amount.clear();
      setState(()=>message='বিজ্ঞাপন সংরক্ষণ হয়েছে। মেয়াদ ৩০ দিন।');await load();
    }catch(e){setState(()=>message='সংরক্ষণ হয়নি: '+e.toString());}
    finally{if(mounted)setState(()=>saving=false);}
  }
  Future<void> toggle(Map<String,dynamic> row,bool value)async{
    try{await Supabase.instance.client.from('rbd_ad_campaigns').update({'is_active':value}).eq('id',row['id']);await load();}
    catch(e){setState(()=>message='আপডেট হয়নি: '+e.toString());}
  }
  Widget field(TextEditingController c,String label,{int lines=1,TextInputType? type})=>Padding(padding:const EdgeInsets.only(bottom:8),child:TextField(controller:c,maxLines:lines,keyboardType:type,decoration:InputDecoration(labelText:label)));
  Widget choice(String label,String value,List<DropdownMenuItem<String>> items,ValueChanged<String?> change)=>Padding(padding:const EdgeInsets.only(bottom:8),child:DropdownButtonFormField<String>(value:value,decoration:InputDecoration(labelText:label),items:items,onChanged:saving?null:change));
  @override Widget build(BuildContext context)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Text('বিজ্ঞাপন ও স্পন্সর আয়',style:Theme.of(context).textTheme.titleLarge),
    const Text('নতুন স্পন্সর বিজ্ঞাপন যোগ করুন। চালু করলে Customer/Driver অ্যাপে Sponsored ব্যানার দেখাবে।'),
    const SizedBox(height:8),
    field(sponsor,'স্পন্সর / কোম্পানির নাম'),field(title,'বিজ্ঞাপনের শিরোনাম'),field(description,'বর্ণনা (ঐচ্ছিক)',lines:2),
    field(imageUrl,'ব্যানার ছবির HTTPS URL (ঐচ্ছিক)'),field(targetUrl,'ওয়েবসাইট URL (ঐচ্ছিক)'),field(amount,'চুক্তির টাকা (৳)',type:const TextInputType.numberWithOptions(decimal:true)),
    choice('কাদের দেখাবে',audience,const [DropdownMenuItem(value:'both',child:Text('Customer + Driver')),DropdownMenuItem(value:'customer',child:Text('Customer')),DropdownMenuItem(value:'driver',child:Text('Driver'))],(v)=>setState(()=>audience=v??'both')),
    choice('প্যাকেজ',packageName,const [DropdownMenuItem(value:'monthly_banner',child:Text('Monthly Banner')),DropdownMenuItem(value:'premium_banner',child:Text('Premium Banner')),DropdownMenuItem(value:'main_sponsor',child:Text('Main Sponsor')),DropdownMenuItem(value:'campaign',child:Text('Campaign Sponsor'))],(v)=>setState(()=>packageName=v??'monthly_banner')),
    choice('বিজ্ঞাপনের স্থান',placement,const [DropdownMenuItem(value:'home_banner',child:Text('Home Banner')),DropdownMenuItem(value:'offers',child:Text('Offers')),DropdownMenuItem(value:'driver_dashboard',child:Text('Driver Dashboard'))],(v)=>setState(()=>placement=v??'home_banner')),
    choice('পেমেন্ট',payment,const [DropdownMenuItem(value:'pending',child:Text('Pending')),DropdownMenuItem(value:'partial',child:Text('Partial')),DropdownMenuItem(value:'paid',child:Text('Paid'))],(v)=>setState(()=>payment=v??'pending')),
    SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('এখনই বিজ্ঞাপন চালু করুন'),value:active,onChanged:saving?null:(v)=>setState(()=>active=v)),
    FilledButton.icon(onPressed:saving?null:save,icon:const Icon(Icons.campaign),label:Text(saving?'সংরক্ষণ হচ্ছে...':'স্পন্সর বিজ্ঞাপন সংরক্ষণ')),
    if(message.isNotEmpty)Padding(padding:const EdgeInsets.all(8),child:Text(message)),
    const Divider(height:28),Row(children:[Expanded(child:Text('স্পন্সর তালিকা ও আয়',style:Theme.of(context).textTheme.titleMedium)),IconButton(onPressed:load,icon:const Icon(Icons.refresh))]),
    Text('মোট চুক্তির মূল্য: ৳'+ads.fold<double>(0,(s,r)=>s+((r['contract_amount'] as num?)?.toDouble()??0)).toStringAsFixed(0)),
    ...ads.map((row)=>Card(child:SwitchListTile(title:Text(row['sponsor_name'].toString()+' · '+row['title'].toString()),subtitle:Text('৳'+row['contract_amount'].toString()+' · পেমেন্ট: '+row['payment_status'].toString()+' · ভিউ '+row['impressions'].toString()+' · ক্লিক '+row['clicks'].toString()),value:row['is_active']==true,onChanged:(v)=>toggle(row,v))))
  ]);
}
