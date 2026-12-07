// Response models of the external API (Tenrai), which follows the Jikan v4 shape.
import 'package:dal_commons/src/model/dal/external_common.dart';

class ExternalClubList implements DataUnion {
  List<ExternalClub>? data;

  ExternalClubList({this.data});

  ExternalClubList.fromList(List<dynamic>? list) {
    data = [];
    if (list == null) return;
    for (var v in list) {
      data?.add(ExternalClub.fromJson(v));
    }
  }

  ExternalClubList.fromJson(Map<String, dynamic>? json) {
    if (json == null) return;
    if (json['data'] != null) {
      data = [];
      json['data'].forEach((v) {
        data?.add(ExternalClub.fromJson(v));
      });
    }
  }

  @override
  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['data'] = this.data?.map((v) => v.toJson()).toList();
    return data;
  }
}

class ExternalClub {
  int? malId;
  String? name;
  String? url;

  ExternalClub({this.malId, this.name, this.url});

  ExternalClub.fromJson(Map<String, dynamic>? json) {
    if (json == null) return;
    malId = json['mal_id'];
    name = json['name'];
    url = json['url'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['mal_id'] = malId;
    data['name'] = name;
    data['url'] = url;
    return data;
  }
}
