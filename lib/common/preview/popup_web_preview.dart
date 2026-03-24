import 'package:crm_admin_portal/theme/theme.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// ignore: must_be_immutable
class PopUpWebPreview extends StatelessWidget {
  String? popUpTitle;
  Uint8List? imagePreview;
  String? popUpText;
  List buttons = [];
  PopUpWebPreview({
    this.popUpTitle,
    this.imagePreview,
    this.popUpText,
    this.buttons = const [],
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(0),
            border: Border.all(color: Colors.black, width: 3),
            //color: Colors.black,
          ),
          padding: const EdgeInsets.all(0.5),
          width: MediaQuery.of(context).size.width * 0.65,
          height: 680,
          child: SingleChildScrollView(
            child: Column(
              children: [
                Container(
                  width: MediaQuery.of(context).size.width,
                  height: 35,
                  color: SiteTheme.primaryBtnColor,
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 200,
                      height: 603,
                      decoration: BoxDecoration(
                        border: Border(
                          right: BorderSide(
                            width: 0.3,
                            color: SiteTheme.themeColor,
                          ),
                          left: BorderSide(
                            width: 0.3,
                            color: SiteTheme.themeColor,
                          ),
                        ),
                      ),
                      child: ListView(
                        children: [
                          Container(
                            width: double.infinity,
                            alignment: Alignment.center,
                            color: SiteTheme.themeColor,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Container(
                                      width: 39,
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.only(top: 5.0),
                                      child: Image.asset(
                                        "images/UDAAN_CONNECT-03.png",
                                        // fit: BoxFit.contain,
                                        width: 70,
                                      ),
                                    ),
                                    InkWell(
                                      child: Container(
                                        padding: const EdgeInsets.only(
                                            top: 8, right: 15),
                                        child: Image.asset(
                                            "images/off-icon.png",
                                            height: 14,
                                            width: 14),
                                      ),
                                      onTap: () async {},
                                    ),
                                  ],
                                ),
                                Container(
                                  padding: const EdgeInsets.only(top: 10),
                                  width: 50,
                                  height: 50,
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    children: [
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(50),
                                        child: const CircleAvatar(
                                          radius: 25,
                                          backgroundImage: AssetImage(
                                              "images/unknown-profile.jpg"),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(10),
                                  child: Center(
                                    child: Center(
                                      child: Text(
                                        textAlign: TextAlign.center,
                                        'asif building material and sanitary'
                                            .toUpperCase(),
                                        style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w500,
                                            fontSize: 11),
                                      ),
                                    ),
                                  ),
                                ),
                                Center(
                                  child: Container(
                                    margin: const EdgeInsets.only(
                                        top: 0, bottom: 20),
                                    child: const Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Text('Dealer',
                                            softWrap: true,
                                            style: TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.w500,
                                                fontSize: 8)),
                                        VerticalDivider(
                                          width: 1,
                                          thickness: 1,
                                          color: Colors.white,
                                        ), //replace dynamic value
                                        Text(
                                          '  |  ',
                                          style: TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w500,
                                              fontSize: 10),
                                        ),
                                        Text(
                                          '11042657',
                                          style: TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w500,
                                              fontSize: 8),
                                        ) //replace dynamic value
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(
                            height: 4,
                          ),
                          ListTile(
                              leading: CircleAvatar(
                                backgroundColor: SiteTheme.themeColor,
                                radius: 12,
                                child: CircleAvatar(
                                  radius: 7,
                                  backgroundColor: SiteTheme.themeColor,
                                  backgroundImage:
                                      const AssetImage('images/Home_icon.png'),
                                ),
                              ),
                              title: const Text('Home',
                                  style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold)),
                              onTap: () => {}),
                          ListTile(
                            leading: CircleAvatar(
                              backgroundColor: SiteTheme.themeColor,
                              radius: 12,
                              child: CircleAvatar(
                                radius: 7,
                                backgroundColor: SiteTheme.themeColor,
                                backgroundImage:
                                    const AssetImage('images/user_fill.png'),
                              ),
                            ),
                            title: const Text('Profile',
                                style: TextStyle(
                                    fontSize: 10, fontWeight: FontWeight.bold)),
                            onTap: () => {},
                          ),
                          ListTile(
                            leading: CircleAvatar(
                              backgroundColor: SiteTheme.themeColor,
                              radius: 12,
                              child: CircleAvatar(
                                radius: 7,
                                backgroundColor: SiteTheme.themeColor,
                                backgroundImage: const AssetImage(
                                    'images/critical_fill.png'),
                              ),
                            ),
                            title: const Text('Sales Performance',
                                style: TextStyle(
                                    fontSize: 10, fontWeight: FontWeight.bold)),
                            onTap: () => {},
                          ),
                          ExpansionTile(
                            leading: CircleAvatar(
                              backgroundColor: SiteTheme.themeColor,
                              radius: 12,
                              child: CircleAvatar(
                                radius: 7,
                                backgroundColor: SiteTheme.themeColor,
                                backgroundImage:
                                    const AssetImage('images/bag_fill.png'),
                              ),
                            ),
                            // textColor: Colors.black,
                            title: const Text(
                              'Orders & Lifting',
                              style: TextStyle(
                                  fontSize: 10, fontWeight: FontWeight.bold),
                            ),

                            trailing: Image.asset(
                              "images/down-arrow.png",
                              width: 9,
                              height: 9,
                            ),
                            children: <Widget>[
                              Padding(
                                padding: const EdgeInsets.only(left: 50),
                                child: Container(
                                  width: 267,
                                  alignment: Alignment.centerRight,
                                  color:
                                      const Color.fromRGBO(255, 244, 109, 0.31),
                                  child: ListTile(
                                    // tileColor: Colors.grey,
                                    title: const Text(
                                      'Orders',
                                      style: TextStyle(
                                        fontSize: 10,
                                        // color: Colors.black,  global.selectedSideMenu = 3 ? theme.primary : colors.black
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    onTap: () => {},
                                    trailing: Image.asset(
                                      "images/right-arrow-new.png",
                                      width: 9,
                                      height: 9,
                                    ),
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.only(left: 50),
                                child: Container(
                                  width: 267,
                                  // color: Color.fromRGBO(28, 190, 210, 0.13),
                                  alignment: Alignment.centerRight,
                                  child: ListTile(
                                    tileColor: const Color.fromRGBO(
                                        28, 190, 210, 0.13),
                                    onTap: () {},
                                    title: const Text(
                                      'Lifting',
                                      style: TextStyle(
                                        fontSize: 10,
                                        // color: Colors.black,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    trailing: Image.asset(
                                      "images/right-arrow-new.png",
                                      width: 9,
                                      height: 9,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          ListTile(
                            leading: const CircleAvatar(
                              radius: 12,
                              backgroundColor: Colors.grey,
                              child: CircleAvatar(
                                radius: 7,
                                backgroundColor: Colors.grey,
                                backgroundImage:
                                    AssetImage('images/group_share.png'),
                              ),
                            ),
                            title: const Text(
                              'Network',
                              style:
                                  TextStyle(fontSize: 10, color: Colors.grey),
                            ),
                            onTap: () => {},
                          ),
                          ListTile(
                            leading: CircleAvatar(
                              backgroundColor: SiteTheme.themeColor,
                              radius: 12,
                              child: CircleAvatar(
                                radius: 7,
                                backgroundColor: SiteTheme.themeColor,
                                backgroundImage:
                                    const AssetImage('images/user_circle.png'),
                              ),
                            ),
                            title: const Text('Information Desk',
                                style: TextStyle(
                                    fontSize: 10, fontWeight: FontWeight.bold)),
                            onTap: () => {},
                          ),
                          const SizedBox(
                            height: 20,
                          ),
                          Align(
                            alignment: Alignment.center,
                            child: Text(
                              "Version: 1.1.7 (182)",
                              style: TextStyle(
                                fontSize: 10,
                                color: SiteTheme.themeColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(
                                height: 15,
                              ),
                              const Text(
                                'Important Communications',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const Divider(
                                color: Color(0xffCBC8C8),
                                thickness: 1,
                              ),
                              const SizedBox(
                                height: 25,
                              ),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Container(
                                    alignment: Alignment.centerLeft,
                                    child: const Text(
                                      'Sales Performance',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  Image.asset(
                                    "images/right_caret.png",
                                    scale: 1.5,
                                  )
                                ],
                              ),
                              const Divider(
                                color: Color(0xffCBC8C8),
                                thickness: 1,
                              ),
                              const SizedBox(
                                height: 10,
                              ),
                              Container(
                                  width: 300,
                                  height: 40,
                                  decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(3),
                                      border: Border.all(
                                          color: Colors.blue.shade200)),
                                  child: const Padding(
                                    padding:
                                        EdgeInsets.symmetric(horizontal: 4),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text('ALL'),
                                        Icon(
                                          Icons.keyboard_arrow_down,
                                          size: 15,
                                        )
                                      ],
                                    ),
                                  )),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceAround,
                                children: [
                                  SizedBox(
                                    width: 300,
                                    child: Column(
                                      children: [
                                        Row(
                                          children: [
                                            const Expanded(
                                              flex: 1,
                                              child: Icon(
                                                CupertinoIcons.chevron_left,
                                                color: Colors.grey,
                                                size: 15,
                                              ),
                                            ),
                                            Expanded(
                                              flex: 3,
                                              child: Column(
                                                children: [
                                                  Row(
                                                    mainAxisAlignment:
                                                        MainAxisAlignment
                                                            .center,
                                                    children: [
                                                      Container(
                                                        padding:
                                                            const EdgeInsets
                                                                .fromLTRB(
                                                                0, 20, 0, 10),
                                                        alignment:
                                                            Alignment.topCenter,
                                                        child: Text(
                                                          "Sales (MT)",
                                                          maxLines: 2,
                                                          textAlign:
                                                              TextAlign.center,
                                                          style: TextStyle(
                                                            height: 1,
                                                            color: SiteTheme
                                                                .primaryBtnColor,
                                                            fontWeight:
                                                                FontWeight.bold,
                                                            fontSize: 12,
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                  Row(
                                                    mainAxisAlignment:
                                                        MainAxisAlignment
                                                            .center,
                                                    children: [
                                                      Container(
                                                        alignment:
                                                            Alignment.topCenter,
                                                        child: const Row(
                                                          children: [
                                                            Text(
                                                              '0.00',
                                                              style: TextStyle(
                                                                fontSize: 12,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w700,
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                  Row(
                                                    mainAxisAlignment:
                                                        MainAxisAlignment
                                                            .center,
                                                    children: [
                                                      Container(
                                                        constraints:
                                                            const BoxConstraints(
                                                          minHeight: 60,
                                                        ),
                                                        alignment:
                                                            Alignment.topCenter,
                                                        padding:
                                                            const EdgeInsets
                                                                .fromLTRB(
                                                                0, 10, 0, 20),
                                                        child: Column(
                                                          mainAxisAlignment:
                                                              MainAxisAlignment
                                                                  .center,
                                                          children: [
                                                            Text(
                                                              'Total Target',
                                                              softWrap: true,
                                                              style: TextStyle(
                                                                color: SiteTheme
                                                                    .primaryBtnColor,
                                                                fontSize: 12,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w500,
                                                              ),
                                                            ),
                                                            Text(
                                                              '0.00',
                                                              softWrap: true,
                                                              style: TextStyle(
                                                                color: SiteTheme
                                                                    .primaryBtnColor,
                                                                fontSize: 12,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w700,
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(
                                              height: 80,
                                              child: VerticalDivider(
                                                thickness: .5,
                                                color: Color.fromRGBO(
                                                    121, 116, 126, 1),
                                              ),
                                            ),
                                            Expanded(
                                                flex: 4,
                                                child: Column(
                                                  children: [
                                                    Row(
                                                      mainAxisAlignment:
                                                          MainAxisAlignment
                                                              .center,
                                                      children: [
                                                        Container(
                                                          padding:
                                                              const EdgeInsets
                                                                  .fromLTRB(
                                                                  0, 20, 0, 10),
                                                          alignment: Alignment
                                                              .topCenter,
                                                          child: Text(
                                                            "Achievement %",
                                                            maxLines: 2,
                                                            textAlign: TextAlign
                                                                .center,
                                                            style: TextStyle(
                                                              height: 1,
                                                              color: SiteTheme
                                                                  .primaryBtnColor,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w700,
                                                              fontSize: 12,
                                                            ),
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                    Row(
                                                      mainAxisAlignment:
                                                          MainAxisAlignment
                                                              .center,
                                                      children: [
                                                        Container(
                                                          alignment: Alignment
                                                              .topCenter,
                                                          child: const Text(
                                                            '0.00',
                                                            style: TextStyle(
                                                              fontSize: 12,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w700,
                                                            ),
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                    Row(
                                                      mainAxisAlignment:
                                                          MainAxisAlignment
                                                              .center,
                                                      children: [
                                                        Container(
                                                          constraints:
                                                              const BoxConstraints(
                                                            minHeight: 60,
                                                          ),
                                                          alignment: Alignment
                                                              .topCenter,
                                                          padding:
                                                              const EdgeInsets
                                                                  .fromLTRB(
                                                                  0, 10, 0, 20),
                                                          child: const Column(
                                                            children: [
                                                              Text(
                                                                '0.00 MT',
                                                                softWrap: true,
                                                                style:
                                                                    TextStyle(
                                                                  fontSize: 12,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w900,
                                                                ),
                                                              ),
                                                              Text(
                                                                ' ahead of total target',
                                                                softWrap: true,
                                                                maxLines: 2,
                                                                style:
                                                                    TextStyle(
                                                                  fontSize: 12,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w500,
                                                                ),
                                                              )
                                                            ],
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ],
                                                )),
                                            Expanded(
                                              flex: 1,
                                              child: Container(
                                                margin: const EdgeInsets.only(
                                                    right: 2),
                                                child: Icon(
                                                  CupertinoIcons.chevron_right,
                                                  color: SiteTheme.themeColor,
                                                  size: 15,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 10),
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Text(
                                              'Run Rate',
                                              style: TextStyle(
                                                color:
                                                    SiteTheme.primaryBtnColor,
                                                fontSize: 12,
                                              ),
                                            )
                                          ],
                                        ),
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Container(
                                              margin:
                                                  const EdgeInsets.only(top: 0),
                                              padding: const EdgeInsets.only(
                                                  left: 5, right: 5),
                                              child: const Text(
                                                'Current',
                                                style: TextStyle(
                                                  color: Color(0xff1CBED2),
                                                  fontSize: 12,
                                                ),
                                              ),
                                            ),
                                            const Text(
                                              '0.00 MT/day',
                                              style: TextStyle(
                                                fontSize: 12,
                                              ),
                                            ),
                                            Container(
                                              padding: const EdgeInsets.only(
                                                  left: 5, right: 5),
                                              child: const Text(
                                                'Asking',
                                                style: TextStyle(
                                                  color: Color(0xff1CBED2),
                                                  fontSize: 12,
                                                ),
                                              ),
                                            ),
                                            const Text(
                                              '0.00 MT/day',
                                              style: TextStyle(fontSize: 12),
                                            ),
                                          ],
                                        )
                                      ],
                                    ),
                                  ),
                                  Row(
                                    children: [
                                      Container(
                                          width: MediaQuery.of(context)
                                                  .size
                                                  .width *
                                              0.1,
                                          padding: const EdgeInsets.fromLTRB(
                                              5, 10, 5, 10),
                                          decoration: const BoxDecoration(
                                            color: Color.fromRGBO(
                                                255, 249, 183, 0.3),
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.black12,
                                                offset: Offset(
                                                  0.0,
                                                  0.0,
                                                ),
                                                blurRadius: 4.0,
                                                spreadRadius: 0.5,
                                              ), //BoxShadow
                                              BoxShadow(
                                                color: Colors.white,
                                                offset: Offset(0.0, 0.0),
                                                blurRadius: 0.0,
                                                spreadRadius: 0.0,
                                              ), //BoxShadow
                                            ],
                                          ),
                                          child: Column(
                                            children: [
                                              Text('Last Month',
                                                  style: TextStyle(
                                                      color: SiteTheme
                                                          .primaryBtnColor,
                                                      fontSize: 10,
                                                      fontWeight:
                                                          FontWeight.w500)),
                                              const SizedBox(height: 10),
                                              const Text('0.00 MT',
                                                  style: TextStyle(
                                                      color: Color(0xff1cbed2),
                                                      fontSize: 14,
                                                      fontWeight:
                                                          FontWeight.w500))
                                            ],
                                          )),
                                      SizedBox(
                                        width:
                                            MediaQuery.of(context).size.width *
                                                0.01,
                                      ),
                                      Container(
                                          width: MediaQuery.of(context)
                                                  .size
                                                  .width *
                                              0.1,
                                          padding: const EdgeInsets.fromLTRB(
                                              5, 10, 5, 10),
                                          decoration: const BoxDecoration(
                                            color: Color.fromRGBO(
                                                255, 249, 183, 0.3),
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.black12,
                                                offset: Offset(
                                                  0.0,
                                                  0.0,
                                                ),
                                                blurRadius: 4.0,
                                                spreadRadius: 0.5,
                                              ), //BoxShadow
                                              BoxShadow(
                                                color: Colors.white,
                                                offset: Offset(0.0, 0.0),
                                                blurRadius: 0.0,
                                                spreadRadius: 0.0,
                                              ), //BoxShadow
                                            ],
                                          ),
                                          child: Column(
                                            children: [
                                              Text('Last Year Current Month',
                                                  style: TextStyle(
                                                      color: SiteTheme
                                                          .primaryBtnColor,
                                                      fontSize: 10,
                                                      fontWeight:
                                                          FontWeight.w500)),
                                              const SizedBox(height: 10),
                                              const Text('0.00 MT',
                                                  style: TextStyle(
                                                      color: Color(0xff1cbed2),
                                                      fontSize: 14,
                                                      fontWeight:
                                                          FontWeight.w500))
                                            ],
                                          )),
                                    ],
                                  )
                                ],
                              ),
                              const SizedBox(
                                height: 10,
                              ),
                              const Text(
                                'Accounts',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const Divider(
                                color: Color(0xffCBC8C8),
                                thickness: 1,
                              ),
                              Container(
                                margin: const EdgeInsets.fromLTRB(0, 15, 0, 0),
                                width: MediaQuery.of(context).size.width * 0.9,
                                decoration: const BoxDecoration(
                                  color: Color.fromRGBO(255, 249, 183, 0.3),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black12,
                                      offset: Offset(
                                        0.0,
                                        0.0,
                                      ),
                                      blurRadius: 4.0,
                                      spreadRadius: 0.5,
                                    ), //BoxShadow
                                    BoxShadow(
                                      color: Colors.white,
                                      offset: Offset(0.0, 0.0),
                                      blurRadius: 0.0,
                                      spreadRadius: 0.0,
                                    ), //BoxShadow
                                  ],
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceEvenly,
                                  children: [
                                    Column(
                                      children: [
                                        Container(
                                          constraints: const BoxConstraints(
                                            minHeight: 40,
                                            maxWidth: 80,
                                          ),
                                          child: Text(
                                            "Total Outstanding",
                                            maxLines: 2,
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              height: 1,
                                              color: SiteTheme.primaryBtnColor,
                                              fontWeight: FontWeight.w700,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ),
                                        const Text(
                                          "₹ 0.00",
                                          style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w700),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(
                                      height: 80,
                                      child: VerticalDivider(
                                        thickness: 1,
                                        color: Color.fromRGBO(121, 116, 126, 1),
                                      ),
                                    ),
                                    Column(
                                      children: [
                                        Container(
                                          constraints: const BoxConstraints(
                                            minHeight: 40,
                                            maxWidth: 80,
                                          ),
                                          child: Text(
                                            "Days Sale Outstanding",
                                            maxLines: 2,
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              height: 1,
                                              color: SiteTheme.primaryBtnColor,
                                              fontWeight: FontWeight.w700,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ),
                                        const Text(
                                          '0 Days',
                                          style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w700),
                                        ),
                                      ],
                                    ),
                                    const Padding(
                                      padding:
                                          EdgeInsets.symmetric(vertical: 10.0),
                                      child: SizedBox(
                                        height: 80,
                                        child: VerticalDivider(
                                          thickness: 1,
                                          color:
                                              Color.fromRGBO(121, 116, 126, 1),
                                        ),
                                      ),
                                    ),
                                    Column(
                                      children: [
                                        Container(
                                          constraints: const BoxConstraints(
                                            minHeight: 40,
                                            maxWidth: 80,
                                          ),
                                          child: Text(
                                            "Security Deposit",
                                            maxLines: 2,
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              height: 1,
                                              color: SiteTheme.primaryBtnColor,
                                              fontWeight: FontWeight.w700,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ),
                                        const Text(
                                          "₹ 0.00",
                                          style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w700),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ]),
                      ),
                    )
                  ],
                ),
                Container(
                  width: MediaQuery.of(context).size.width,
                  height: 35,
                  color: SiteTheme.primaryBtnColor,
                ),
              ],
            ),
          ),
        ),
        if (popUpTitle != '' && popUpText != '')
          Positioned(
            top: 35,
            left: 5.5,
            child: Container(
              width: MediaQuery.of(context).size.width * 0.65,
              height: 680,
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: Color.fromRGBO(0, 0, 0, 0.1),
                borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(16),
                    bottomRight: Radius.circular(16)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 10,
                  ),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Stack(
                    children: [
                      Align(
                        alignment: Alignment.bottomRight,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 60),
                          width: 350,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(6),
                            color: Colors.white,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.max,
                            children: [
                              const SizedBox(height: 16),
                              Center(
                                child: Text(
                                  popUpTitle ?? '',
                                  style: const TextStyle(
                                    color: Colors.black,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxHeight: 450.0,
                                ),
                                child: Scrollbar(
                                  thickness: 4,
                                  thumbVisibility: true,
                                  child: SingleChildScrollView(
                                    child: Column(
                                      children: [
                                        if (imagePreview != null) ...[
                                          Container(
                                            padding:
                                                const EdgeInsets.only(right: 5),
                                            width: MediaQuery.of(context)
                                                .size
                                                .width,
                                            child: ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(8.0),
                                              child: Image.memory(
                                                imagePreview!,
                                                fit: BoxFit.fill,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(
                                            height: 16,
                                          ),
                                        ],
                                        Center(
                                          child: Text(
                                            popUpText ?? '',
                                            style: const TextStyle(
                                              color: Colors.black,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 16),
                                        GridView.builder(
                                          shrinkWrap:
                                              true, // Let the GridView size itself based on its content
                                          physics:
                                              const NeverScrollableScrollPhysics(), // Disable GridView scrolling
                                          gridDelegate:
                                              const SliverGridDelegateWithFixedCrossAxisCount(
                                            crossAxisCount:
                                                2, // 2 buttons per row
                                            mainAxisSpacing:
                                                0, // Spacing between rows
                                            crossAxisSpacing:
                                                0, // Spacing between columns
                                            mainAxisExtent: 50,
                                          ),
                                          itemCount: buttons.length,
                                          itemBuilder: (context, index) {
                                            return Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.spaceEvenly,
                                              mainAxisSize: MainAxisSize.min,
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.center,
                                              children: [
                                                Flexible(
                                                  child: ElevatedButton(
                                                    style: ElevatedButton
                                                        .styleFrom(
                                                      padding:
                                                          const EdgeInsets.all(
                                                              10),
                                                      disabledBackgroundColor:
                                                          SiteTheme
                                                              .primaryBtnColor,
                                                      foregroundColor:
                                                          Colors.white,
                                                      shape:
                                                          RoundedRectangleBorder(
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(5),
                                                      ),
                                                    ),
                                                    onPressed: null,
                                                    child: Text(
                                                      buttons[index],
                                                      softWrap: true,
                                                      style: const TextStyle(
                                                          color: Colors.white),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            );
                                          },
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Positioned(
                        top: 0,
                        right: 0,
                        child: IconButton(
                          style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.all(0)),
                          onPressed: null,
                          icon: const Icon(
                            CupertinoIcons.clear_thick_circled,
                            color: Colors.black87,
                          ),
                        ),
                      )
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
