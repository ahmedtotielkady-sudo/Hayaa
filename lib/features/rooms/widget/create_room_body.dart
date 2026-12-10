import 'dart:io';
import 'package:country_picker/country_picker.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:modal_progress_hud_nsn/modal_progress_hud_nsn.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../../../core/Utils/app_images.dart';
import '../../../core/Utils/local_store.dart';
import '../../agencies/widgets/custom_image_picker.dart';
import '../../agencies/widgets/seperated_text.dart';
import '../../auth/choice between registration and login/widgets/gradiant_button.dart';


class CreateRoomBody extends StatefulWidget{
  _CreateRoomBody createState()=>_CreateRoomBody();
}


class _CreateRoomBody extends State<CreateRoomBody>{
  File? imageFile;
  bool showPickedFile = false;
  bool _showspinner=false;
  TextEditingController _namefield = TextEditingController();
  String mycountry="";
  @override
  Widget build(BuildContext context) {
    final double screenHeight = MediaQuery.of(context).size.height;
    final double screenWidth = MediaQuery.of(context).size.width;
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title:
        const Text("Hayaa Room", style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: ModalProgressHUD(
        inAsyncCall: _showspinner,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                showPickedFile == false
                    ? CustomImagePicker(
                  screenWidth: screenWidth,
                  onTap: () {
                    _pickImage();
                  },
                )
                    : InkWell(
                  onTap: () {
                    _pickImage();
                  },
                  child: CircleAvatar(
                    radius: 75,
                    backgroundImage: showPickedFile
                        ? FileImage(imageFile!)
                        : AssetImage(AppImages.UserImage) as ImageProvider,
                  ),
                ),
                const SeperatedText(
                  tOne: "Room Name ",
                  tTwo: "*",
                ),
                const SizedBox(
                  height: 10,
                ),
                TextField(
                  controller: _namefield,
                  decoration: InputDecoration(
                      hintText: "Please Enter Name",
                      hintStyle: TextStyle(fontSize: screenWidth * 0.035)),
                ),
                const SeperatedText(
                  tOne: "Country",
                  tTwo: "*",
                ),
                const SizedBox(
                  height: 10,
                ),
                ElevatedButton(
                  onPressed: () {
                    showCountryPicker(
                      context: context,
                      exclude: <String>['KN', 'MF'],
                      favorite: <String>['SE'],
                      showPhoneCode: true,
                      onSelect: (Country country) {
                        setState(() { mycountry = country.name; });
                      },
                      countryListTheme: CountryListThemeData(
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(40.0),
                          topRight: Radius.circular(40.0),
                        ),
                        // Optional. Styles the search field.
                        inputDecoration: InputDecoration(
                          labelText: 'Search',
                          hintText: 'Start typing to search',
                          prefixIcon: const Icon(Icons.search),
                          border: OutlineInputBorder(
                            borderSide: BorderSide(
                              color: const Color(0xFF8C98A8).withOpacity(0.2),
                            ),
                          ),
                        ),
                        searchTextStyle: TextStyle(
                          color: Colors.blue,
                          fontSize: 18,
                        ),
                      ),
                    );
                  },
                  child:Text('اختار دولتك').tr(args: ['اختار دولتك']),
                ),
                const SizedBox(
                  height: 30,
                ),
                GradiantButton(
                    screenWidth: screenWidth,
                    buttonLabel: "Create Room",
                    onPressed: () async{
                      if(imageFile==null){
                        AllarmError("برجاء اختيار صورة للغرفة");
                      }
                      else if(_namefield.text==""){
                        AllarmError("برجاء ادخال اسم الغرفة");
                      }
                      else if(mycountry==""){
                        AllarmError("برجاء ادخال الدولة");
                      }
                      else{
                        Allarm();
                      }
                      //Navigator.pushNamed(context, AgencyAgentView.id);
                    },
                    buttonRatio: 0.8),
                const SizedBox(
                  height: 30,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
  void Allarm() {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text("هل انت متاكد من انشاء الغرفة"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(dialogContext);
                setState(() => _showspinner = true);
                try {
                  final user = await LocalStore.instance.currentUser();
                  if (user == null) throw StateError('يجب تسجيل الدخول أولاً');
                  final selectedImage = imageFile;
                  if (selectedImage == null) throw StateError('اختر صورة للغرفة أولاً');
                  final source = img.decodeImage(await selectedImage.readAsBytes());
                  if (source == null) throw StateError('تعذر قراءة صورة الغرفة');
                  final compressed = img.copyResize(source, width: 800);
                  final bytes = img.encodeJpg(compressed, quality: 85);
                  final appDir = await getApplicationDocumentsDirectory();
                  final mediaDir = Directory(p.join(appDir.path, 'hayaa_media', 'rooms'));
                  await mediaDir.create(recursive: true);
                  final roomId = 'room_${DateTime.now().microsecondsSinceEpoch}_${user['uid']}';
                  final imagePath = p.join(mediaDir.path, '$roomId.jpg');
                  await File(imagePath).writeAsBytes(bytes, flush: true);
                  await LocalStore.instance.createRoom(
                    roomId: roomId,
                    ownerUid: user['uid'].toString(),
                    name: _namefield.text.trim(),
                    photoPath: imagePath,
                    country: mycountry,
                    seatCount: 9,
                  );
                  await LocalStore.instance.setUserRoom(user['uid'].toString(), roomId);
                  if (!mounted) return;
                  setState(() => _showspinner = false);
                  Navigator.pop(context);
                } catch (error) {
                  if (!mounted) return;
                  setState(() => _showspinner = false);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('تعذر إنشاء الغرفة: $error')),
                  );
                }
              },
              child: const Text("نعم"),
            ),
            const SizedBox(height: 30),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text("الغاء"),
            ),
          ],
        ),
      ),
    );
  }
  void AllarmError(String error) {
    showDialog(
        context: context,
        builder: (BuildContext context) {
          return AlertDialog(
              title: Text("ملحوظة"),
              content: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(error),
                  SizedBox(height: 70,),
                  ElevatedButton(onPressed: (){
                    Navigator.pop(context);
                  }, child: Text("تعديل")),
                ],
              )
          );
        });
  }
  @override
  void dispose() {
    _namefield.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final xFile = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (xFile == null || !mounted) return;
    final tempImage = File(xFile.path);
    setState(() {
      imageFile = tempImage;
      showPickedFile = true;
    });
  }
}
