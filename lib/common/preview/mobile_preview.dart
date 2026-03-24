import 'dart:typed_data';

import 'package:crm_admin_portal/theme/theme.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

// ignore: must_be_immutable
class MobilePreview extends StatelessWidget {
  Uint8List? imagePreview;
  String? hpaiText;
  String? appName;
  MobilePreview({this.imagePreview, this.hpaiText, this.appName, super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.black, width: 3),
        //color: Colors.black,
      ),
      padding: const EdgeInsets.all(0.5),
      child: Container(
        width: 320,
        height: 680,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: Colors.black, width: 3),
        ),
        child: ClipRect(
          child: Column(
            children: [
              Container(
                decoration: const BoxDecoration(
                  color: Color(0xff0032A0),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(26),
                    topRight: Radius.circular(26),
                  ),
                ),
                height: 50,
                child: const Row(
                  children: [
                    SizedBox(
                      width: 10,
                    ),
                    Icon(
                      Icons.menu,
                      color: Colors.white,
                      size: 24,
                    ),
                    SizedBox(
                      width: 15,
                    ),
                    Text(
                      'Home',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                      ),
                    )
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12.0, 8.0, 12.0, 8.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(
                      height: 4,
                    ),
                    if (imagePreview != null) ...[
                      SizedBox(
                        height: 100,
                        width: MediaQuery.of(context).size.width,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8.0),
                          child: Image.memory(
                            imagePreview!,
                            fit: BoxFit.fill,
                          ),
                        ),
                      ),
                      const SizedBox(
                        height: 10,
                      ),
                    ],
                    Text(
                      appName == 'UDAAN_CONNECT'
                          ? 'Important Communications'
                          : 'High Priority Action Items',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Divider(
                      color: Color(0xffCBC8C8),
                      thickness: 1,
                    ),
                    Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(bottom: 5),
                          child: hpaiText != null && hpaiText != ''
                              ? Container(
                                  alignment: Alignment.centerLeft,
                                  width: double.infinity,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    border: Border.all(
                                      color: Colors.grey.withOpacity(0.2),
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.grey.withOpacity(0.2),
                                        spreadRadius: 0.5,
                                        blurRadius: 1.5,
                                        offset: const Offset(
                                            0, 0), // changes position of shadow
                                      ),
                                    ],
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(4),
                                    child: Text(
                                      hpaiText!,
                                      softWrap: true,
                                      style: const TextStyle(
                                        color: Color(0xff1D1D1D),
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                )
                              : null,
                        ),
                      ],
                    ),
                    const SizedBox(
                      height: 10,
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                        height: 30,
                        decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(3),
                            border: Border.all(color: Colors.blue.shade200)),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 4),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                      mainAxisAlignment: MainAxisAlignment.start,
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
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    padding:
                                        const EdgeInsets.fromLTRB(0, 20, 0, 10),
                                    alignment: Alignment.topCenter,
                                    child: Text(
                                      "Sales (MT)",
                                      maxLines: 2,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        height: 1,
                                        color: SiteTheme.primaryBtnColor,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    alignment: Alignment.topCenter,
                                    child: const Row(
                                      children: [
                                        Text(
                                          '0.00',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    constraints: const BoxConstraints(
                                      minHeight: 60,
                                    ),
                                    alignment: Alignment.topCenter,
                                    padding:
                                        const EdgeInsets.fromLTRB(0, 10, 0, 20),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          'Total Target',
                                          softWrap: true,
                                          style: TextStyle(
                                            color: SiteTheme.primaryBtnColor,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                        Text(
                                          '0.00',
                                          softWrap: true,
                                          style: TextStyle(
                                            color: SiteTheme.primaryBtnColor,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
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
                            color: Color.fromRGBO(121, 116, 126, 1),
                          ),
                        ),
                        Expanded(
                            flex: 4,
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.fromLTRB(
                                          0, 20, 0, 10),
                                      alignment: Alignment.topCenter,
                                      child: Text(
                                        "Achievement %",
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
                                  ],
                                ),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Container(
                                      alignment: Alignment.topCenter,
                                      child: const Text(
                                        '0.00',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Container(
                                      constraints: const BoxConstraints(
                                        minHeight: 60,
                                      ),
                                      alignment: Alignment.topCenter,
                                      padding: const EdgeInsets.fromLTRB(
                                          0, 10, 0, 20),
                                      child: const Column(
                                        children: [
                                          Text(
                                            '0.00 MT',
                                            softWrap: true,
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                          Text(
                                            ' ahead of total target',
                                            softWrap: true,
                                            maxLines: 2,
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w500,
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
                            margin: const EdgeInsets.only(right: 2),
                            child: Icon(
                              CupertinoIcons.chevron_right,
                              color: SiteTheme.themeColor,
                              size: 15,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Run Rate',
                          style: TextStyle(
                            color: SiteTheme.primaryBtnColor,
                            fontSize: 12,
                          ),
                        )
                      ],
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          margin: const EdgeInsets.only(top: 0),
                          padding: const EdgeInsets.only(left: 5, right: 5),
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
                          padding: const EdgeInsets.only(left: 5, right: 5),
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
                    ),
                    const SizedBox(
                      height: 8,
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        Container(
                          width: 130,
                          padding: const EdgeInsets.fromLTRB(5, 10, 5, 10),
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
                          child: Column(
                            children: [
                              Text('Last Month',
                                  style: TextStyle(
                                      color: SiteTheme.primaryBtnColor,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w500)),
                              const SizedBox(height: 10),
                              const Text('0.00 MT',
                                  style: TextStyle(
                                      color: Color(0xff1cbed2),
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500))
                            ],
                          ),
                        ),
                        Container(
                            width: 130,
                            padding: const EdgeInsets.fromLTRB(5, 10, 5, 10),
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
                            child: Column(
                              children: [
                                Text('Last Year Current Month',
                                    style: TextStyle(
                                        color: SiteTheme.primaryBtnColor,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w500)),
                                const SizedBox(height: 10),
                                const Text('0.00 MT',
                                    style: TextStyle(
                                        color: Color(0xff1cbed2),
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500))
                              ],
                            )),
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
                      margin: const EdgeInsets.fromLTRB(0, 0, 0, 0),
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
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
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
                                    fontSize: 10, fontWeight: FontWeight.w700),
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
                                    fontSize: 10, fontWeight: FontWeight.w700),
                              ),
                            ],
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 10.0),
                            child: SizedBox(
                              height: 80,
                              child: VerticalDivider(
                                thickness: 1,
                                color: Color.fromRGBO(121, 116, 126, 1),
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
                                    fontSize: 10, fontWeight: FontWeight.w700),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
