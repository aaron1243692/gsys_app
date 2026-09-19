import 'package:flutter/material.dart';
import '../services/api_client.dart';
class AsyncView<T> extends StatelessWidget {
  const AsyncView({super.key,required this.future,required this.builder,required this.onRetry});
  final Future<T> future; final Widget Function(T) builder; final VoidCallback onRetry;
  @override Widget build(BuildContext context)=>FutureBuilder<T>(future:future,builder:(context,s){
    if(s.connectionState!=ConnectionState.done)return const Center(child:CircularProgressIndicator());
    if(s.hasError){final m=s.error is ApiException?(s.error as ApiException).message:'Unable to load this page.';return Center(child:Padding(padding:const EdgeInsets.all(24),child:Column(mainAxisSize:MainAxisSize.min,children:[Text(m,textAlign:TextAlign.center),const SizedBox(height:12),FilledButton.icon(onPressed:onRetry,icon:const Icon(Icons.refresh),label:const Text('Retry'))])));}
    return builder(s.data as T);
  });
}
class InfoCard extends StatelessWidget {
  const InfoCard({super.key,required this.title,required this.children,this.onTap});
  final String title;final List<Widget> children;final VoidCallback? onTap;
  @override Widget build(BuildContext context)=>Card(child:InkWell(onTap:onTap,borderRadius:BorderRadius.circular(12),child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(title,style:Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight:FontWeight.bold)),const SizedBox(height:8),...children]))));
}
Widget detail(String label,Object? value)=>Padding(padding:const EdgeInsets.only(bottom:5),child:Text('$label: ${value??'—'}'));
