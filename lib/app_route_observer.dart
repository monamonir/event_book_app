import 'package:flutter/material.dart';

/// Tracks route pushes/pops so Home can refresh when Event Details is closed.
final RouteObserver<PageRoute<dynamic>> appRouteObserver =
    RouteObserver<PageRoute<dynamic>>();
