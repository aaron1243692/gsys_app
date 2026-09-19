import '../models/session.dart';
import 'api_client.dart';
class GuardianService {
  GuardianService(this.session,{this.onUnauthorized});
  final UserSession session; final Future<void> Function()? onUnauthorized;
  ApiClient get _api=>ApiClient(token:session.token,onUnauthorized:onUnauthorized);
  Future<Map<String,dynamic>> dashboard()=>_map(_api.get('guardian/dashboard'));
  Future<List<dynamic>> children()=>_list(_api.get('guardian/children'));
  Future<Map<String,dynamic>> child(int id)=>_map(_api.get('guardian/children/$id'));
  Future<Map<String,dynamic>> grades(int id,[int? year])=>_map(_api.get('guardian/children/$id/grades',query:year==null?null:{'school_year_id':year}));
  Future<Map<String,dynamic>> profile()=>_map(_api.get('guardian/profile'));
  Future<void> updateProfile(Map<String,dynamic> body)=>_api.put('guardian/profile',body:body);
}
Future<Map<String,dynamic>> _map(Future<dynamic> value)async=>Map<String,dynamic>.from(await value);
Future<List<dynamic>> _list(Future<dynamic> value)async=>List<dynamic>.from(await value);
