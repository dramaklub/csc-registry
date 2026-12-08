import 'package:flutter/material.dart';

abstract final class RequestType {
  static const heading = TextStyle(
    fontFamily: 'Nunito',
    fontSize: 32,
    height: 1.15,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.6,
  );
  static const label = TextStyle(
    fontFamily: 'DM Sans',
    fontSize: 14,
    height: 1.35,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
  );
  static const control = TextStyle(
    fontFamily: 'DM Sans',
    fontSize: 16,
    height: 1.3,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
  );
  static const action = TextStyle(
    fontFamily: 'DM Sans',
    fontSize: 16,
    height: 1.3,
    fontWeight: FontWeight.w700,
    letterSpacing: 0,
  );
}
