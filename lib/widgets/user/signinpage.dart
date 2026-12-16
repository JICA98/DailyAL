import 'package:dailyanimelist/api/anilist/anilist_auth.dart';
import 'package:dailyanimelist/api/auth/auth.dart';
import 'package:dailyanimelist/api/maluser.dart';
import 'package:dailyanimelist/generated/l10n.dart';
import 'package:dailyanimelist/user/user.dart';
import 'package:dailyanimelist/util/image_decode.dart';
import 'package:dailyanimelist/widgets/avatarwidget.dart';
import 'package:dailyanimelist/widgets/custombutton.dart';
import 'package:dal_commons/dal_commons.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../constant.dart';
import '../../main.dart';

class SigninWidget extends StatefulWidget {
  final bool isIntro;
  final VoidCallback? update;
  const SigninWidget({Key? key, this.isIntro = false, this.update})
      : super(key: key);

  @override
  _SigninWidgetState createState() => _SigninWidgetState();
}

class _SigninWidgetState extends State<SigninWidget> {
  late AuthStatus previousStatus;
  UserProf? _userProf;
  bool hasError = false;
  late final VoidCallback _userListener;

  @override
  void dispose() {
    user.removeListener(_userListener);
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    previousStatus = user.status;
    _userListener = () {
      if (widget.update != null) {
        widget.update!();
      }
      if (mounted) setState(() {});
      if (widget.isIntro &&
          user.status != previousStatus &&
          user.status == AuthStatus.AUTHENTICATED) {
        getUserData();
      }
    };
    Future.delayed(Duration.zero).then((value) {
      if (mounted) user.addListener(_userListener);
    });
    if (user.status == AuthStatus.AUTHENTICATED && widget.isIntro) {
      getUserData();
    }
  }

  getUserData() async {
    try {
      _userProf = await MalUser.getUserInfo();
    } catch (e) {
      hasError = true;
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    var widgets = <Widget>[];
    if (user.status == AuthStatus.AUTHENTICATED && widget.isIntro) {
      if (_userProf == null) {
        widgets = [
          Container(
            child: Center(
              child: loadingCenter(),
            ),
          ),
          SB.h20,
          textWidget(S.current.Loading_Profile)
        ];
      } else {
        widgets = [
          AvatarWidget(
            url: _userProf?.picture,
            radius: BorderRadius.circular(50),
            height: 100,
            width: 100,
          ),
          SB.h20,
          textWidget(hasError
              ? S.current.Logged_In
              : '${S.current.Logged_In_as} ${_userProf?.name}'),
        ];
      }
    } else {
      widgets = [
        Padding(
            padding: EdgeInsets.symmetric(horizontal: 50),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 80,
                  height: 80,
                  child: CircleAvatar(
                    backgroundColor: Colors.black,
                    backgroundImage: appLogoImage,
                  ),
                ),
                const SizedBox(
                  width: 10,
                ),
                Container(
                  width: 80,
                  height: 80,
                  child: CircleAvatar(
                    backgroundImage: AssetImage("assets/images/mal-icon.png"),
                  ),
                ),
                const SizedBox(
                  width: 10,
                ),
                Container(
                  width: 80,
                  height: 80,
                  child: CircleAvatar(
                    backgroundImage: AssetImage("assets/images/anilist.png"),
                  ),
                )
              ],
            )),
        const SizedBox(
          height: 40,
        ),
        textWidget(signInText),
        const SizedBox(
          height: 30,
        ),
        Container(
          padding: EdgeInsets.symmetric(horizontal: 20),
          width: double.infinity,
          height: 45,
          child: PlainButton(
            onPressed: () => _handleSignIn(),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
            child: Text(
              S.current.Tap_to_Sign_In,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 15),
            ),
          ),
        ),
        SB.h30,
        // Keep manual input only for debug mode as a fallback
        if (kDebugMode)
          Container(
            padding: EdgeInsets.symmetric(horizontal: 20),
            width: 500,
            child: TextFormField(
              decoration: InputDecoration(
                  hintText: "Enter callback URL manually (debug)"),
              onFieldSubmitted: (value) async {
                var uri = Uri.tryParse(value);
                if (uri == null || !(await MalAuth.checkIfSignIn(uri))) {
                  showToast("Couldn't handle Code");
                }
              },
            ),
          ),
        SB.h30,
        // ─── AniList connect section ───
        _buildAniListConnectSection(),
      ];
    }

    return Center(
      child: Stack(
        children: [
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: widgets,
          )
        ],
      ),
    );
  }

  void _handleSignIn() {
    MalAuth.handleSignIn();
    Future.delayed(Duration(seconds: 45)).then((value) {
      if (user.status != AuthStatus.AUTHENTICATED) {
        logDal("timed out");
        showToast(S.current.Setup_timed_out);
        if (mounted)
          setState(() {
            user.status = AuthStatus.UNAUTHENTICATED;
          });
      } else {
        if (mounted) setState(() {});
      }
    });
  }

  Widget textWidget(String text) {
    return Text(
      text,
      textAlign: TextAlign.center,
      style: TextStyle(fontSize: 15),
    );
  }

  String get signInText => user.status == AuthStatus.INPROGRESS
      ? S.current.Account_fetch_details
      : user.status == AuthStatus.AUTHENTICATED
          ? S.current.Logged_In
          : S.current.Sign_in_Suggestions;

  Widget _buildAniListConnectSection() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 30),
          child: Row(
            children: [
              Expanded(child: Divider()),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text('AniList',
                    style: TextStyle(fontSize: 13, color: Colors.grey)),
              ),
              Expanded(child: Divider()),
            ],
          ),
        ),
        SB.h20,
        if (user.isAniListConnected) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.check_circle,
                  color: const Color(0xFF3DB4F2), size: 18),
              const SizedBox(width: 6),
              Text(
                user.anilistUser?.name ?? 'AniList Connected',
                style: TextStyle(fontSize: 14),
              ),
            ],
          ),
          SB.h10,
          Container(
            padding: EdgeInsets.symmetric(horizontal: 20),
            width: double.infinity,
            height: 40,
            child: OutlinedButton(
              onPressed: () async {
                await AniListAuth.signOut();
                if (mounted) setState(() {});
              },
              child: Text('Disconnect AniList'),
            ),
          ),
        ] else
          Container(
            padding: EdgeInsets.symmetric(horizontal: 20),
            width: double.infinity,
            height: 40,
            child: OutlinedButton.icon(
              onPressed: () => AniListAuth.handleSignIn(),
              icon: Icon(Icons.link, size: 18),
              label: Text('Connect AniList'),
            ),
          ),
        SB.h20,
      ],
    );
  }
}
