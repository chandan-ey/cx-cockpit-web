import 'package:data_table_2/data_table_2.dart';
import 'package:flutter/material.dart';

class PageNumber extends StatefulWidget {
  const PageNumber({
    super.key,
    required PaginatorController controller,
    required int totalDataCount,
  })  : _controller = controller,
        totalDataLength = totalDataCount;

  final PaginatorController _controller;
  final int totalDataLength;

  @override
  PageNumberState createState() => PageNumberState();
}

class PageNumberState extends State<PageNumber> {
  void update() {
    setState(() {});
  }

  @override
  void initState() {
    super.initState();
    widget._controller.addListener(update);
  }

  @override
  void dispose() {
    widget._controller.removeListener(update);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Checking instance id to see if build is called
    // on different ones
    // Due to some reasons when using this widget
    // with AsyncPaginatedDatatable2 the widget is instatiotaed once
    // though it's state is created 3 times upon first loading
    // of the Custom pager example
    // print(identityHashCode(this));
    return Text(widget._controller.isAttached
        ? 'Page: ${1 + ((widget._controller.currentRowIndex + 1) / widget._controller.rowsPerPage).floor()} of '
            '${(widget.totalDataLength / widget._controller.rowsPerPage).ceil()}'
        : 'Page: x of y');
  }
}

class CustomPager extends StatefulWidget {
  CustomPager(this.totalDataCount, this.currentPage, this.listLength,
      this.controller, this.callBack,
      {super.key});
  final int totalDataCount;
  int currentPage;
  final int listLength;
  final PaginatorController controller;
  Function callBack;

  @override
  CustomPagerState createState() => CustomPagerState();
}

class CustomPagerState extends State<CustomPager> {
  // int currentPage = 0;
  int listLength = 10;

  @override
  void initState() {
    super.initState();
    setState(() {
      // currentPage = widget.currentPage;
      listLength = widget.listLength;
    });
    widget.controller.addListener(() {
      setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    // skip this build pass
    if (!widget.controller.isAttached) return const SizedBox();
    return Container(
      width: 300,
      height: 40,
      decoration: const BoxDecoration(
        color: Colors.white,
      ),
      child: Theme(
          data: Theme.of(context).copyWith(
              iconTheme: const IconThemeData(color: Colors.white),
              textTheme:
                  const TextTheme(titleMedium: TextStyle(color: Colors.white))),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(widget.controller.isAttached
                  ? 'Showing ${1 + (widget.currentPage * listLength)} - ${((widget.currentPage + 1) * listLength)} of '
                      '${(widget.totalDataCount)}'
                  : 'Page: x of y'),
              // PageNumber(
              //     controller: widget.controller,
              //     totalDataCount: widget.totalDataCount),
              // Text(widget.controller.isAttached
              //     ? 'Page: ${1 + ((widget.controller.currentRowIndex + 1) / widget.controller.rowsPerPage).floor()} of '
              //         '${(widget.totalDataCount / widget.controller.rowsPerPage).ceil()}'
              //     : 'Page: x of y'),
              IconButton(
                  onPressed: widget.currentPage > 0
                      ? () async {
                          //widget.controller.goToFirstPage();
                          setState(() {
                            var x =
                                (((widget.controller.currentRowIndex + 1) /
                                            widget.controller.rowsPerPage)
                                        .floor()) /
                                    widget.listLength;
                            double xx = double.parse(x.toString());
                            widget.currentPage = xx.floor();

                          });
                          print('currentPage ${widget.currentPage}');
                          widget.callBack(widget.currentPage);
                        }
                      : null,
                  icon: Icon(
                    Icons.skip_previous,
                    color: widget.currentPage > 0 ? Colors.black : Colors.grey,
                  )),
              IconButton(
                  onPressed: widget.currentPage > 0
                      ? () async {
                          //widget.controller.goToFirstPage();
                          setState(() {
                            var x = widget.currentPage -
                                1 -
                                (((widget.controller.currentRowIndex + 1) /
                                            widget.controller.rowsPerPage)
                                        .floor()) /
                                    widget.listLength;


                            double xx = double.parse(x.toString());
                            widget.currentPage = xx.ceil();
                          });
                          print('currentPage ${widget.currentPage}');
                          widget.callBack(widget.currentPage);
                        }
                      : null,
                  icon: Icon(
                    Icons.chevron_left_sharp,
                    color: widget.currentPage > 0 ? Colors.black : Colors.grey,
                  )),
              IconButton(
                  onPressed: ((widget.currentPage + 1) * listLength) <
                          widget.totalDataCount
                      ? () async {
                          //widget.controller.goToFirstPage();
                          setState(() {
                            widget.currentPage = widget.currentPage +
                                (1 +
                                    ((((widget.controller.currentRowIndex + 1) /
                                                widget.controller.rowsPerPage)
                                            .floor()) /
                                        widget.listLength)) as int;
                          });
                          print('currentPage ${widget.currentPage}');
                          widget.callBack(widget.currentPage);
                        }
                      : null,
                  icon: Icon(
                    Icons.chevron_right_sharp,
                    color: ((widget.currentPage + 1) * listLength) <
                            widget.totalDataCount
                        ? Colors.black
                        : Colors.grey,
                  )),
              IconButton(
                  onPressed: ((widget.currentPage + 1) * listLength) <
                          widget.totalDataCount
                      ? () async {
                          setState(() {
                            var quotient = (widget.totalDataCount / listLength);
                            if (quotient == quotient.toInt()) {
                              print(
                                  "The quotient is an integer: ${quotient.toInt()}");
                              widget.currentPage = quotient.toInt() - 1;
                            } else {
                              print("The quotient is a double: $quotient");
                              widget.currentPage = quotient.floor();
                            }
                            // currentPage =
                            //     (widget.totalDataCount / listLength).round();
                          });
                          print('currentPage ${widget.currentPage}');
                          widget.callBack(widget.currentPage);
                        }
                      : null,
                  icon: Icon(
                    Icons.skip_next,
                    color: ((widget.currentPage + 1) * listLength) <
                            widget.totalDataCount
                        ? Colors.black
                        : Colors.grey,
                  ))
            ],
          )),
    );
  }
}
