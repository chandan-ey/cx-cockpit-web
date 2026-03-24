import 'dart:typed_data';

import 'package:flutter/material.dart';

class PushNotificationMobilePreview extends StatefulWidget {
  Uint8List? imagePreview;
  String? notificationTitle, notifiactionText;
  String? appName;

  PushNotificationMobilePreview(
      {this.imagePreview,
      this.notificationTitle,
      this.notifiactionText,
      this.appName,
      super.key});

  @override
  State<PushNotificationMobilePreview> createState() =>
      _PushNotificationMobilePreviewState();
}

class _PushNotificationMobilePreviewState
    extends State<PushNotificationMobilePreview> {
  bool arrowIconDown = true;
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
          child: Stack(
            alignment: Alignment.center,
            children: [
              Image.asset("images/mobile_lock_screen.png",
                  fit: BoxFit.fill, height: 680),
              Container(
                height: !arrowIconDown ? 220 : 90,
                width: 300,
                padding: const EdgeInsets.all(12.0),
                decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    color: Colors.black.withOpacity(.5)),
                child: Column(
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              width: 30,
                              height: 30,
                              child: Image.asset(widget.appName == 'UDAAN_PRO'
                                  ? 'images/UDAN_PRO_APP_ICON.jpg'
                                  : 'images/UDAAN_Connect_Icon.png'),
                            ),
                            const SizedBox(
                              width: 10,
                            ),
                            SizedBox(
                              width: !arrowIconDown ? 210 : 165,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    widget.appName == 'UDAAN_PRO'
                                        ? 'UDAAN Pro'
                                        : 'UDAAN Connect',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                        color: Colors.white),
                                  ),
                                  Text(
                                    widget.notificationTitle!,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.normal,
                                        fontSize: 12,
                                        color: Colors.white),
                                  ),
                                  Text(
                                    widget.notifiactionText!,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.normal,
                                        fontSize: 11,
                                        color: Colors.white),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        if (widget.imagePreview != null) ...[
                          const SizedBox(width: 2),
                          if (arrowIconDown)
                            SizedBox(
                              height: 35,
                              width: 35,
                              child: ClipRRect(
                                child: Image.memory(
                                  widget.imagePreview!,
                                  fit: BoxFit.fill,
                                ),
                              ),
                            ),
                          if (arrowIconDown)
                            const SizedBox(
                              width: 5,
                            ),
                          IconButton(
                            onPressed: () {
                              setState(() {
                                arrowIconDown = !arrowIconDown;
                              });
                            },
                            constraints: const BoxConstraints(),
                            padding: const EdgeInsets.all(0),
                            icon: Icon(
                              arrowIconDown
                                  ? Icons.keyboard_arrow_down
                                  : Icons.keyboard_arrow_up,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (!arrowIconDown) ...[
                      const SizedBox(
                        height: 5,
                      ),
                      SizedBox(
                        height: 125,
                        width: 125,
                        child: ClipRRect(
                          child: Image.memory(
                            widget.imagePreview!,
                            fit: BoxFit.fill,
                          ),
                        ),
                      ),
                    ]
                  ],
                ),
              )
            ],
          ),
        ),
      ),
    );
  }
}
