
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';


toastMessage(String message,Color backgroundColor, [isShort = true, int gravity = 2]) {
  return Fluttertoast.showToast(
      msg: message,
      toastLength: isShort ? Toast.LENGTH_SHORT : Toast.LENGTH_LONG,
      gravity: gravity == 2
          ? ToastGravity.BOTTOM
          : (gravity == 1 ? ToastGravity.CENTER : ToastGravity.TOP),
      backgroundColor: backgroundColor,
      textColor: Colors.white,
      fontSize: 16.0);
}
