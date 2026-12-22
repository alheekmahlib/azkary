import 'dart:async';
import 'dart:convert';
import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:lottie/lottie.dart';

import '../../../core/services/api_client.dart';
import '../../../core/services/notification_ids.dart';
import '../../../core/services/notifications_helper.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/motion.dart';
import '../../../core/utils/constants/api_constants.dart';
import '../../../core/widgets/app_widgets.dart';

part 'controllers/local_notifications_controller.dart';
part 'data/models/post_model.dart';
part 'screens/notification_screen.dart';
