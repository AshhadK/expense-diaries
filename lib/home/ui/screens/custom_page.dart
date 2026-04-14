import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../constants/constants.dart';
import '../../../custom_widgets/box_shadow_widget.dart';
import '../../../custom_widgets/custom_add_button.dart';
import '../../../custom_widgets/custom_widgets.dart';
import '../../bloc/home_bloc.dart';
import 'home_page.dart';

class CustomPage extends StatefulWidget {
  final String title;
  final List<Map<String, dynamic>> list;
  final int value;
  final Function onTap;
  final List<List<Color>>? gradientColorsList;
  final HomeBloc homeBloc;
  final void Function(Map<String, dynamic>) onDismissed;

  const CustomPage({
    super.key,
    required this.title,
    required this.list,
    required this.value,
    required this.onTap,
    required this.homeBloc,
    this.gradientColorsList,
    required this.onDismissed,
  });

  @override
  CustomPageState createState() => CustomPageState();
}

class CustomPageState extends State<CustomPage> {
  String? selectedCategory;

  bool _isDeletable(String name) {
    return name != 'Al Meezan' && name != 'Pak Qatar';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButtonLocation: FloatingActionButtonLocation.endTop,
      floatingActionButton: FloatingActionButton(
        onPressed: () {},
        child: const Icon(Icons.grid_view_rounded),
      ),
      appBar: AppBar(
        centerTitle: true,
        title: Text(
          "${widget.title.toUpperCase()}S",
          style: TextStyle(
            color: primaryColor,
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w900,
            fontSize: 20,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const HomePage()),
            );
          },
        ),
      ),
      body: SingleChildScrollView(
        child: SafeArea(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 15,
                  horizontal: 20,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    widget.title == 'expense'
                        ? BlocBuilder<HomeBloc, HomeState>(
                            bloc: widget.homeBloc,
                            builder: (context, state) {
                              return FilterOptionsWidget(
                                homeBloc: widget.homeBloc,
                                page: widget.title,
                              );
                            },
                          )
                        : Container(),
                    BlocBuilder<HomeBloc, HomeState>(
                      bloc: widget.homeBloc,
                      builder: (context, state) {
                        return Flexible(
                          child: Column(
                            children: [
                              widget.list.isEmpty
                                  ? BoxShadowWidget(
                                      boxShadowChild: Center(
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 15,
                                          ),
                                          child: const Text(
                                            "No Data to Display",
                                          ),
                                        ),
                                      ),
                                    )
                                  : ListView.builder(
                                      physics:
                                          const NeverScrollableScrollPhysics(),
                                      shrinkWrap: true,
                                      itemCount: widget.list.length,
                                      itemBuilder: (context, index) {
                                        final type = widget.list[index];
                                        String subtitleText = '';

                                        double percentage = widget.value != 0
                                            ? (type["amount"] /
                                                  widget.value *
                                                  100)
                                            : 0;
                                        subtitleText =
                                            "${percentage.toStringAsFixed(1)}%";
                                        return Column(
                                          children: [
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                vertical: 5,
                                              ),
                                              child: widget.title != 'expense'
                                                  ? _isDeletable(type["name"])
                                                      ? Dismissible(
                                                          key: ValueKey(
                                                            '${widget.title}_${index}_${type["name"]}_${type["amount"]}_${type["date"] ?? ''}_${type["time"] ?? ''}',
                                                          ),
                                                          direction:
                                                              DismissDirection
                                                                  .startToEnd,
                                                          background: Container(
                                                            color: errorRed,
                                                            alignment: Alignment
                                                                .centerLeft,
                                                            padding:
                                                                const EdgeInsets.symmetric(
                                                              horizontal: 20,
                                                            ),
                                                            child: const Icon(
                                                              Icons.delete,
                                                              color: Colors.white,
                                                            ),
                                                          ),
                                                          onDismissed: (_) {
                                                            widget.onDismissed(
                                                              type,
                                                            );
                                                          },
                                                          child: BoxShadowWidget(
                                                            boxShadowChild: ListTile(
                                                              title: Text(
                                                                type["name"],
                                                                style:
                                                                    const TextStyle(
                                                                  fontFamily:
                                                                      'Poppins',
                                                                  color: Colors
                                                                      .black,
                                                                  fontSize: 16,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w500,
                                                                ),
                                                              ),
                                                              subtitle:
                                                                  widget.title ==
                                                                          'expense'
                                                                      ? Text(
                                                                          subtitleText,
                                                                        )
                                                                      : null,
                                                              leading:
                                                                  widget.title ==
                                                                          'expense'
                                                                      ? Container(
                                                                          height:
                                                                              55,
                                                                          width:
                                                                              55,
                                                                          padding:
                                                                              const EdgeInsets.all(
                                                                            10,
                                                                          ),
                                                                          decoration:
                                                                              BoxDecoration(
                                                                            gradient:
                                                                                LinearGradient(
                                                                              colors: widget
                                                                                  .gradientColorsList![index],
                                                                              begin:
                                                                                  Alignment.topCenter,
                                                                              end:
                                                                                  Alignment.bottomCenter,
                                                                              stops: const [
                                                                                0.3,
                                                                                1.0,
                                                                              ],
                                                                            ),
                                                                            borderRadius:
                                                                                BorderRadius.circular(50),
                                                                          ),
                                                                          child:
                                                                              Image.asset(
                                                                            type["logo"],
                                                                            fit:
                                                                                BoxFit.fill,
                                                                          ),
                                                                        )
                                                                      : SizedBox(
                                                                          height:
                                                                              55,
                                                                          width:
                                                                              55,
                                                                          child:
                                                                              Image.asset(
                                                                            type["logo"],
                                                                            fit:
                                                                                BoxFit.fill,
                                                                          ),
                                                                        ),
                                                              trailing:
                                                                  widget.title !=
                                                                          'expense'
                                                                      ? Text(
                                                                          "Rs. ${type["amount"]}",
                                                                          style:
                                                                              TextStyle(
                                                                            fontFamily:
                                                                                'Poppins',
                                                                            fontWeight:
                                                                                FontWeight.w600,
                                                                            color:
                                                                                successGreen,
                                                                            fontSize:
                                                                                14,
                                                                          ),
                                                                        )
                                                                      : Text(
                                                                          "Rs. ${type["amount"]}",
                                                                          style:
                                                                              TextStyle(
                                                                            fontFamily:
                                                                                'Poppins',
                                                                            fontWeight:
                                                                                FontWeight.w600,
                                                                            color:
                                                                                errorRed,
                                                                            fontSize:
                                                                                14,
                                                                          ),
                                                                        ),
                                                              onTap: () {
                                                                widget.homeBloc.add(
                                                                  OnChangeExpenseType(
                                                                    expenseType:
                                                                        type["name"],
                                                                  ),
                                                                );
                                                              },
                                                            ),
                                                          ),
                                                        )
                                                      : BoxShadowWidget(
                                                          boxShadowChild: ListTile(
                                                            title: Text(
                                                              type["name"],
                                                              style:
                                                                  const TextStyle(
                                                                fontFamily:
                                                                    'Poppins',
                                                                color:
                                                                    Colors.black,
                                                                fontSize: 16,
                                                                fontWeight:
                                                                    FontWeight.w500,
                                                              ),
                                                            ),
                                                            subtitle:
                                                                widget.title ==
                                                                        'expense'
                                                                    ? Text(
                                                                        subtitleText)
                                                                    : null,
                                                            leading:
                                                                widget.title ==
                                                                        'expense'
                                                                    ? Container(
                                                                        height:
                                                                            55,
                                                                        width:
                                                                            55,
                                                                        padding:
                                                                            const EdgeInsets.all(
                                                                          10,
                                                                        ),
                                                                        decoration:
                                                                            BoxDecoration(
                                                                          gradient:
                                                                              LinearGradient(
                                                                            colors:
                                                                                widget.gradientColorsList![index],
                                                                            begin:
                                                                                Alignment.topCenter,
                                                                            end:
                                                                                Alignment.bottomCenter,
                                                                            stops: const [
                                                                              0.3,
                                                                              1.0,
                                                                            ],
                                                                          ),
                                                                          borderRadius:
                                                                              BorderRadius.circular(50),
                                                                        ),
                                                                        child:
                                                                            Image.asset(
                                                                          type["logo"],
                                                                          fit:
                                                                              BoxFit.fill,
                                                                        ),
                                                                      )
                                                                    : SizedBox(
                                                                        height:
                                                                            55,
                                                                        width:
                                                                            55,
                                                                        child:
                                                                            Image.asset(
                                                                          type["logo"],
                                                                          fit:
                                                                              BoxFit.fill,
                                                                        ),
                                                                      ),
                                                            trailing:
                                                                widget.title !=
                                                                        'expense'
                                                                    ? Text(
                                                                        "Rs. ${type["amount"]}",
                                                                        style:
                                                                            TextStyle(
                                                                          fontFamily:
                                                                              'Poppins',
                                                                          fontWeight:
                                                                              FontWeight.w600,
                                                                          color:
                                                                              successGreen,
                                                                          fontSize:
                                                                              14,
                                                                        ),
                                                                      )
                                                                    : Text(
                                                                        "Rs. ${type["amount"]}",
                                                                        style:
                                                                            TextStyle(
                                                                          fontFamily:
                                                                              'Poppins',
                                                                          fontWeight:
                                                                              FontWeight.w600,
                                                                          color:
                                                                              errorRed,
                                                                          fontSize:
                                                                              14,
                                                                        ),
                                                                      ),
                                                            onTap: () {
                                                              widget.homeBloc.add(
                                                                OnChangeExpenseType(
                                                                  expenseType:
                                                                      type["name"],
                                                                ),
                                                              );
                                                            },
                                                          ),
                                                        )
                                                  : BoxShadowWidget(
                                                      boxShadowChild: ListTile(
                                                        title: Text(
                                                          type["name"],
                                                          style:
                                                              const TextStyle(
                                                            fontFamily: 'Poppins',
                                                            color: Colors.black,
                                                            fontSize: 16,
                                                            fontWeight:
                                                                FontWeight.w500,
                                                          ),
                                                        ),
                                                        subtitle:
                                                            widget.title ==
                                                                    'expense'
                                                                ? Text(
                                                                    subtitleText)
                                                                : null,
                                                        leading:
                                                            widget.title ==
                                                                    'expense'
                                                                ? Container(
                                                                    height: 55,
                                                                    width: 55,
                                                                    padding:
                                                                        const EdgeInsets
                                                                            .all(
                                                                      10,
                                                                    ),
                                                                    decoration:
                                                                        BoxDecoration(
                                                                      gradient:
                                                                          LinearGradient(
                                                                        colors: widget
                                                                            .gradientColorsList![index],
                                                                        begin: Alignment
                                                                            .topCenter,
                                                                        end: Alignment
                                                                            .bottomCenter,
                                                                        stops: const [
                                                                          0.3,
                                                                          1.0,
                                                                        ],
                                                                      ),
                                                                      borderRadius:
                                                                          BorderRadius
                                                                              .circular(50),
                                                                    ),
                                                                    child:
                                                                        Image.asset(
                                                                      type[
                                                                          "logo"],
                                                                      fit: BoxFit
                                                                          .fill,
                                                                    ),
                                                                  )
                                                                : SizedBox(
                                                                    height: 55,
                                                                    width: 55,
                                                                    child:
                                                                        Image.asset(
                                                                      type["logo"],
                                                                      fit: BoxFit
                                                                          .fill,
                                                                    ),
                                                                  ),
                                                        trailing: widget.title !=
                                                                'expense'
                                                            ? Text(
                                                                "Rs. ${type["amount"]}",
                                                                style:
                                                                    TextStyle(
                                                                  fontFamily:
                                                                      'Poppins',
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w600,
                                                                  color:
                                                                      successGreen,
                                                                  fontSize: 14,
                                                                ),
                                                              )
                                                            : Text(
                                                                "Rs. ${type["amount"]}",
                                                                style:
                                                                    TextStyle(
                                                                  fontFamily:
                                                                      'Poppins',
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w600,
                                                                  color:
                                                                      errorRed,
                                                                  fontSize: 14,
                                                                ),
                                                              ),
                                                        onTap: () {
                                                          widget.homeBloc.add(
                                                            OnChangeExpenseType(
                                                              expenseType:
                                                                  type["name"],
                                                            ),
                                                          );
                                                        },
                                                      ),
                                                    ),
                                            ),
                                            if (state.expenseType ==
                                                type["name"])
                                              ListView.builder(
                                                physics:
                                                    const NeverScrollableScrollPhysics(),
                                                shrinkWrap: true,
                                                itemCount: state
                                                    .newExpenseListWithType
                                                    .length,
                                                itemBuilder: (context, index) {
                                                  final type = state
                                                      .newExpenseListWithType[index];

                                                  return Container(
                                                    margin:
                                                        const EdgeInsets.symmetric(
                                                      vertical: 10,
                                                    ),
                                                    padding:
                                                        const EdgeInsets.only(
                                                      left: 20,
                                                    ),
                                                    child: BoxShadowWidget(
                                                      boxShadowChild: ListTile(
                                                        title: Text(
                                                          "${type['title']}",
                                                          style:
                                                              const TextStyle(
                                                            fontFamily:
                                                                'Poppins',
                                                            color: Colors
                                                                .black,
                                                            fontSize: 15,
                                                            fontWeight:
                                                                FontWeight
                                                                    .w500,
                                                          ),
                                                        ),
                                                        subtitle: Text(
                                                          "${type['date']}",
                                                          style:
                                                              const TextStyle(
                                                            fontSize: 12,
                                                          ),
                                                        ),
                                                        trailing: Text(
                                                          "Rs. ${type["amount"]}",
                                                          style: TextStyle(
                                                            fontFamily:
                                                                'Poppins',
                                                            fontWeight:
                                                                FontWeight.w600,
                                                            color: errorRed,
                                                            fontSize: 14,
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                  );
                                                },
                                              ),
                                          ],
                                        );
                                      },
                                    ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 5,
                                ),
                                decoration: const BoxDecoration(
                                  border: Border(
                                    bottom: BorderSide(
                                      color: Colors.grey,
                                      width: 1.0,
                                    ),
                                  ),
                                ),
                                child: ListTile(
                                  title: Text(
                                    "${widget.title.toCapitalized()} Balance",
                                  ),
                                  trailing: Text(
                                    "Rs. ${widget.value}",
                                    style: TextStyle(
                                      fontFamily: 'Poppins',
                                      fontWeight: FontWeight.w600,
                                      color: widget.title == 'expense'
                                          ? errorRed
                                          : successGreen,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                              ),
                              GestureDetector(
                                onTap: () {
                                  widget.onTap();
                                },
                                child: CustomAddButton(
                                  btnText:
                                      'Add ${widget.title.toCapitalized()}',
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              const Divider(),
            ],
          ),
        ),
      ),
    );
  }
}