import 'package:flutter/material.dart';
import 'package:websonix/pages/login/musictype.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String? selectedGender;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 102,
              ),
              Text(
                "Enter your Profile",
                style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 26.49,
                    color: Colors.white),
              ),
              Text("Details",
                  style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 26.49,
                      color: Colors.white)),
              SizedBox(
                height: 25,
              ),
              Text(
                'Username',
                style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 18,
                    color: Colors.white),
              ),
              SizedBox(
                height: 12,
              ),
              TextFormField(
                style: TextStyle(color: Colors.white),
                decoration: InputDecoration(
                    focusedBorder: OutlineInputBorder(
                        borderSide: BorderSide(
                          width: 2,
                          color: Colors.white,
                        ),
                        borderRadius: BorderRadius.circular(22)),
                    hintText: "Your name",
                    hintStyle: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 18,
                        color: Color(0xFF858585)),
                    border: OutlineInputBorder(
                        borderSide: BorderSide(
                          color: Color(0xFF6F6F6F),
                        ),
                        borderRadius: BorderRadius.circular(22))),
              ),
              SizedBox(
                height: 25,
              ),
              Text(
                'DOB',
                style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 18,
                    color: Colors.white),
              ),
              SizedBox(
                height: 8,
              ),
              TextFormField(
                style: TextStyle(color: Colors.white),
                decoration: InputDecoration(
                    focusedBorder: OutlineInputBorder(
                        borderSide: BorderSide(
                          width: 2,
                          color: Colors.white,
                        ),
                        borderRadius: BorderRadius.circular(22)),
                    hintText: "Date of Birth",
                    hintStyle: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 18,
                        color: Color(0xFF858585)),
                    border: OutlineInputBorder(
                        borderSide: BorderSide(
                          color: Color(0xFF6F6F6F),
                        ),
                        borderRadius: BorderRadius.circular(22))),
              ),
              SizedBox(
                height: 25,
              ),
              Text("Gender",
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Colors.white)),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Expanded(
                    child: RadioListTile<String>(
                      activeColor: Color(0xFFE817BB),
                      title: Text(
                        "Male",
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w600),
                      ),
                      value: "Male",
                      groupValue: selectedGender,
                      onChanged: (value) {
                        setState(() {
                          selectedGender = value;
                        });
                      },
                    ),
                  ),

                  // Female Radio Button
                  Expanded(
                    child: RadioListTile<String>(
                      activeColor: Color(0xFFE817BB),
                      //  fillColor:  WidgetStatePropertyAll(Colors.white),
                      title: Text(
                        "Female",
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w600),
                      ),
                      value: "Female",
                      groupValue: selectedGender,
                      onChanged: (value) {
                        setState(() {
                          selectedGender = value;
                        });
                      },
                    ),
                  ),
                ],
              ),
              SizedBox(
                height: 81,
              ),
              Align(
                alignment: Alignment.centerRight,
                child: SizedBox(
                  width: 97,
                  height: 47,
                  child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                          padding: EdgeInsets.all(10),
                          backgroundColor: Colors.white),
                      onPressed: () {
                        Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => MusictypePage(),
                            ));
                      },
                      child: Text(
                        'Done',
                        style: TextStyle(
                            color: Colors.black,
                            fontSize: 18,
                            fontWeight: FontWeight.w600),
                      )),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }
}
