import 'package:easy_localization/easy_localization.dart';
import 'package:flag/flag.dart';
import 'package:flutter/material.dart';
import 'package:hayaa_main/features/rooms/view/create_room_view.dart';
import 'package:hayaa_main/features/rooms/view/room_view.dart';
import 'package:hayaa_main/core/Utils/local_store.dart';
import 'package:hayaa_main/models/room_model.dart';
import '../../../core/Utils/app_colors.dart';
import '../../../core/Utils/app_images.dart';
import '../../../models/user_model.dart';
import '../../search/view/search_view.dart';
import '../models/room_model.dart';
import 'horezintal_rooms_section.dart';
import 'horizontal_event_slider.dart';
import 'sub_screens_section.dart';
import 'vertical_rooms_list_view_builder.dart';

class HomeViewBody extends StatefulWidget {
  const HomeViewBody({super.key});

  @override
  State<HomeViewBody> createState() => _HomeViewBodyState();
}

class _HomeViewBodyState extends State<HomeViewBody> {
  UserModel userModel = UserModel(
    "email", "name", "gende", "photo", "id", "phonenumber", "devicetoken",
    "0", "0", "", "", "ar", "", "", "", "0", "0", "1",
  );
  String _uid = '';
  bool _loading = true;
  List<RoomModels> _rooms = [];
  final List<String> _eventImages = [];
  final List<String> countryCodes = Flags.flagsCode;

  @override
  void initState() {
    super.initState();
    _loadLocalHome();
  }

  Future<void> _loadLocalHome() async {
    final store = LocalStore.instance;
    final user = await store.currentUser();
    if (!mounted) return;
    if (user == null) {
      setState(() => _loading = false);
      return;
    }
    _uid = user['uid']?.toString() ?? '';
    final roomId = await store.getUserRoom(_uid);
    final rooms = await store.getRooms();
    final currentRoom = roomId == null ? null : await store.getRoom(roomId);
    final currentUser = await store.getUserById(_uid) ?? user;
    if (!mounted) return;
    setState(() {
      userModel
        ..name = currentUser['name']?.toString() ?? ''
        ..id = _uid
        ..phonenumber = currentUser['phone']?.toString() ?? ''
        ..photo = currentUser['photo_path']?.toString() ?? ''
        ..gender = currentUser['gender']?.toString() ?? ''
        ..birthdate = currentUser['birthdate']?.toString() ?? ''
        ..country = currentUser['country']?.toString() ?? ''
        ..bio = currentUser['bio']?.toString() ?? ''
        ..coin = (currentUser['coins'] ?? 0).toString()
        ..daimond = (currentUser['diamonds'] ?? 0).toString()
        ..vip = (currentUser['vip'] ?? 0).toString()
        ..level = (currentUser['level'] ?? 1).toString()
        ..exp = (currentUser['exp'] ?? 0).toString()
        ..myroom = roomId ?? '';
      _rooms = rooms.map((r) => RoomModels(
        _uid, r['room_id'].toString(), '', '', '', r['wallpaper_path']?.toString() ?? '',
        r['password_hash']?.toString() ?? '', r['owner_uid'].toString(),
        r['name']?.toString() ?? '', '', (r['seat_count'] ?? 9).toString(),
        r['photo_path']?.toString() ?? '',
      )).toList();
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final height = MediaQuery.of(context).size.height;
    return Scaffold(
      appBar: AppBar(
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [AppColors.app3MainColor, AppColors.appMainColor],
              begin: Alignment.topLeft,
              end: Alignment.topRight,
            ),
          ),
        ),
        actions: [
          IconButton(
            onPressed: () => Navigator.pushNamed(context, SearchView.id),
            icon: const Icon(Icons.search, color: Colors.white),
          ),
          IconButton(
            onPressed: () async {
              if (userModel.myroom.isEmpty) {
                Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => CreateRoomView(),
                )).then((_) => _loadLocalHome());
                return;
              }
              await LocalStore.instance.joinRoom(userModel.myroom, _uid, role: 'owner');
              if (!mounted) return;
              Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => RoomView(userModel.myroom, true, userModel.name, _uid),
              ));
            },
            icon: Icon(
              userModel.myroom.isEmpty ? Icons.add_home_outlined : Icons.home_filled,
              color: Colors.white,
            ),
          ),
          SizedBox(width: width * 0.08),
          const Text("مجاورون", style: TextStyle(fontFamily: "Hayah", fontSize: 18, color: Colors.white)).tr(args: ['مجاورون']),
          const SizedBox(width: 8),
          const Text("شعبي", style: TextStyle(fontFamily: "Hayah", fontSize: 18, color: Colors.white)).tr(args: ['شعبي']),
          const SizedBox(width: 8),
          const Text("متعلق", style: TextStyle(fontFamily: "Hayah", fontSize: 18, color: Colors.white)).tr(args: ['متعلق']),
          const SizedBox(width: 8),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _uid.isEmpty
              ? const Center(child: Text('لا توجد جلسة محلية. سجّل الدخول أولاً.'))
              : Padding(
                  padding: const EdgeInsets.only(bottom: 18),
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 5),
                          child: HorizontalEventSlider(
                            screenHight: height,
                            screenWidth: width,
                            images: _eventImages,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(top: 8, right: 8, left: 8),
                          child: SubScreensSection(screenHight: height, screenWidth: width),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(top: 2, right: 8, left: 8),
                          child: HorezintalSection(
                            screenWidth: width,
                            screenHight: height,
                            rooms: [
                              RoomModel(userImage: AppImages.p1, name: "Name", image: AppImages.roomImage2),
                              RoomModel(userImage: AppImages.p3, name: "Name", image: AppImages.roomImage),
                              RoomModel(userImage: AppImages.p1, name: "Name", image: AppImages.roomImage3),
                              RoomModel(userImage: AppImages.p2, name: "Name", image: AppImages.roomImage2),
                            ],
                          ),
                        ),
                        ListTile(
                          title: Text("الدول", style: TextStyle(color: Colors.pink, fontFamily: "Questv1")),
                          trailing: const Text("Show All"),
                        ),
                        SizedBox(
                          height: 80,
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            itemCount: 8,
                            itemBuilder: (context, index) => Padding(
                              padding: const EdgeInsets.all(2),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Flag.fromString(countryCodes[index], height: 40, width: 60),
                                  const SizedBox(height: 5),
                                  Text(Flag.fromString(countryCodes[index], height: 40, width: 60).country,
                                    style: const TextStyle(fontSize: 12)),
                                ],
                              ),
                            ),
                          ),
                        ),
                        if (_rooms.isEmpty)
                          const Padding(
                            padding: EdgeInsets.all(24),
                            child: Text('لا توجد غرف محلية حتى الآن'),
                          )
                        else
                          Padding(
                            padding: const EdgeInsets.only(top: 2, right: 8, left: 8, bottom: 8),
                            child: VerticalRoomsListViewBuilder(
                              rooms: _rooms,
                              screenWidth: width,
                              screenHight: height,
                            ),
                          ),
                        Padding(
                          padding: const EdgeInsets.only(top: 9, bottom: 18),
                          child: HorizontalEventSlider(
                            screenHight: height,
                            screenWidth: width,
                            images: _eventImages,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
    );
  }
}
