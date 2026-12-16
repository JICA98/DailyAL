// Response models of the external API (Tenrai), which follows the Jikan v4 shape.
import 'external_common.dart';

class ExternalFriendList implements DataUnion {
  List<ExternalFriend>? friends;
  int? count;
  ExternalFriendList.fromList(List<dynamic>? list, data) {
    friends = list?.map<ExternalFriend>((e) => ExternalFriend.fromJson(e)).toList() ?? [];
    count = data['count'];
  }
  ExternalFriendList.fromJson(Map<String, dynamic>? json) {
    if (json == null) return;
    friends = ((json['friends'] ?? []) as List)
            .map<ExternalFriend>((e) => ExternalFriend.fromJson(e))
            .toList() ??
        [];
    count = json['count'];
  }
  @override
  Map<String, dynamic> toJson() {
    return {'friends': friends, 'count': count};
  }
}

class ExternalFriend {
  ExternalUser? user;
  String? lastOnline;
  String? friendsSince;

  ExternalFriend({this.user, this.lastOnline, this.friendsSince});

  ExternalFriend.fromJson(Map<String, dynamic>? json) {
    if (json == null) return;
    user = json['user'] != null ? ExternalUser.fromJson(json['user']) : null;
    lastOnline = json['last_online'];
    friendsSince = json['friends_since'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['user'] = user?.toJson();
    data['last_online'] = lastOnline;
    data['friends_since'] = friendsSince;
    return data;
  }
}
