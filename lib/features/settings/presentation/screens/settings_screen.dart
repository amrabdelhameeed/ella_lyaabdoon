import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:ella_lyaabdoon/features/home/data/app_lists.dart';
import 'package:ella_lyaabdoon/core/di/di.dart';
import 'package:ella_lyaabdoon/core/services/app_services_database_provider.dart';
import 'package:ella_lyaabdoon/core/services/cache_helper.dart';
import 'package:ella_lyaabdoon/features/settings/presentation/widgets/color_picker_dialog.dart';
import 'package:ella_lyaabdoon/features/streak/services/streak_service.dart';
import 'package:ella_lyaabdoon/features/location/logic/location_cubit.dart';
import 'package:ella_lyaabdoon/features/location/logic/location_state.dart';
import 'package:ella_lyaabdoon/features/settings/logic/settings_cubit.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:share_plus/share_plus.dart';
import 'package:ella_lyaabdoon/core/constants/app_routes.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:external_app_launcher_plus/external_app_launcher_plus.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:ella_lyaabdoon/features/settings/presentation/widgets/suggest_zikr_dialog.dart';
import 'package:showcaseview/showcaseview.dart';
import 'package:ella_lyaabdoon/core/services/data_export_import_service.dart';

import 'package:ella_lyaabdoon/core/notifications/notification_helper.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  List<PendingNotificationRequest> _scheduledNotifications = [];
  bool _isLoadingNotifications = true;
  final InAppReview _inAppReview = InAppReview.instance;

  void _launchUrl(String url) async {
    _logEvent('url_launched', parameters: {'url': url});
    final uri = Uri.parse(url);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  void _showVideoDialog(BuildContext context) {
    _logEvent('app_idea_video_opened');

    final controller = YoutubePlayerController(
      initialVideoId: 'Hxz9g5Z6MMg',
      flags: YoutubePlayerFlags(
        autoPlay: true,
        mute: false,
        enableCaption: AppServicesDBprovider.currentLocale() == 'en',
        useHybridComposition: true,
      ),
    );

    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Video',
      transitionDuration: const Duration(milliseconds: 200),
      pageBuilder: (_, __, ___) {
        return Scaffold(
          backgroundColor: Colors.black,
          body: SafeArea(
            child: Center(
              child: AspectRatio(
                aspectRatio: 9 / 16,
                child: YoutubePlayer(
                  controller: controller,
                  showVideoProgressIndicator: true,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _handleReviewRequest() async {
    _logEvent('rate_app_clicked');

    final isAvailable = await _inAppReview.isAvailable();

    if (isAvailable) {
      await _inAppReview.requestReview();
      _logEvent('rate_app_shown');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            // backgroundColor: Colors.green,
            content: Text('thank_you_for_rating'.tr()),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } else {
      _logEvent('store_listing_opened');
      await _inAppReview.openStoreListing();
    }
  }

  // Showcase Keys
  final GlobalKey _scheduledKey = GlobalKey();
  final GlobalKey _themeKey = GlobalKey();
  final GlobalKey _languageKey = GlobalKey();
  final GlobalKey _locationKey = GlobalKey();
  final GlobalKey _playAyahKey = GlobalKey();
  final GlobalKey _widgetKey = GlobalKey();

  final _ayahPreviewController = StreamController<bool>.broadcast();
  bool _isPreviewPlaying = false;
  Timer? _previewTimer;

  @override
  void initState() {
    super.initState();

    _logScreenView();
  }

  // Future<void> _playAyahPreview() async {
  //   if (_isPreviewPlaying) return;

  //   final String reciterId = AppServicesDBprovider.getAyahReciter();

  //   if (reciterId.isEmpty || reciterId == 'OFF') {
  //     debugPrint('Reciter is OFF. Not playing any ayah.');
  //     return;
  //   }

  //   final validReciter = AppLists.reciters.firstWhere(
  //     (r) => r['id'] == reciterId,
  //     orElse: () =>
  //         AppLists.reciters.firstWhere((r) => r['id'] == 'ar.muhammadayyoub'),
  //   );

  //   _logEvent(
  //     'ayah_preview_play',
  //     parameters: {'reciter': validReciter['id'] ?? 'OFF'},
  //   );

  //   _isPreviewPlaying = true;
  //   if (!_ayahPreviewController.isClosed) {
  //     _ayahPreviewController.add(true);
  //   }

  //   quranAudioCubit.playAyah(validReciter['id']!, 4731);

  //   _previewTimer?.cancel();
  //   _previewTimer = Timer(const Duration(seconds: 8), _stopAyahPreview);
  // }

  // void _stopAyahPreview() {
  //   if (!_isPreviewPlaying) return;

  //   _logEvent('ayah_preview_stop');

  //   quranAudioCubit.stop();

  //   _isPreviewPlaying = false;

  //   if (!_ayahPreviewController.isClosed) {
  //     _ayahPreviewController.add(false);
  //   }

  //   _previewTimer?.cancel();
  //   _previewTimer = null;
  // }

  @override
  void dispose() {
    _previewTimer?.cancel();
    _ayahPreviewController.close();
    super.dispose();
  }

  void _logScreenView() {
    FirebaseAnalytics.instance.logScreenView(
      screenName: 'SettingsScreen',
      screenClass: 'SettingsScreen',
    );
  }

  void _logEvent(String eventName, {Map<String, Object>? parameters}) {
    kReleaseMode
        ? FirebaseAnalytics.instance.logEvent(
            name: eventName,
            parameters: parameters,
          )
        : null;
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return MultiBlocProvider(
      providers: [
        BlocProvider<SettingsCubit>(create: (_) => SettingsCubit()),
        BlocProvider<LocationCubit>(create: (_) => LocationCubit()),
      ],
      child: ShowCaseWidget(
        builder: (context) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!CacheHelper.getBool('settings_showcase_shown2')) {
              ShowCaseWidget.of(context).startShowCase([
                // if (_scheduledNotifications.isNotEmpty) _scheduledKey,
                _playAyahKey,
                _locationKey,
                _widgetKey,
              ]);
              CacheHelper.setBool('settings_showcase_shown2', true);
              _logEvent('showcase_shown');
            }
          });

          return Scaffold(
            appBar: AppBar(
              title: Text('settings_screen'.tr()),
              centerTitle: false,
            ),
            body: BlocBuilder<SettingsCubit, SettingsState>(
              builder: (context, state) {
                final cubit = context.read<SettingsCubit>();

                return ListView(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  children: [
                    /// NOTIFICATION SETTINGS SECTION
                    // _buildSectionHeader(context, 'notifications'.tr()),
                    // Card(
                    //   margin: const EdgeInsets.symmetric(
                    //     horizontal: 16,
                    //     vertical: 4,
                    //   ),
                    //   child: ListTile(
                    //     leading: Icon(
                    //       Icons.notifications_active_outlined,
                    //       color: colorScheme.primary,
                    //     ),
                    //     title: Text('notification_settings'.tr()),
                    //     subtitle: Text(
                    //       'notification_settings_desc'.tr(),
                    //       style: Theme.of(
                    //         context,
                    //       ).textTheme.bodySmall?.copyWith(color: Colors.grey),
                    //     ),
                    //     trailing: const Icon(Icons.chevron_right),
                    //     onTap: () =>
                    //         context.pushNamed(AppRoutes.notificationSettings),
                    //   ),
                    // ),
                    // const SizedBox(height: 16),

                    /// QURAN APP SECTION
                    _buildSectionHeader(context, 'open_quran'.tr()),
                    Card(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      child: ListTile(
                        leading: Stack(
                          alignment: Alignment.topRight,
                          children: [
                            Icon(
                              Icons.auto_stories,
                              color: colorScheme.primary,
                            ),
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: Colors.red,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                        ),
                        title: Row(
                          children: [
                            Text('open_quran'.tr()),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: colorScheme.primary.withOpacity(.12),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                'New'.tr(),
                                style: Theme.of(context).textTheme.labelSmall
                                    ?.copyWith(
                                      color: colorScheme.primary,
                                      fontWeight: FontWeight.w600,
                                    ),
                              ),
                            ),
                          ],
                        ),
                        subtitle: Text(
                          'open_quran_desc'.tr(),
                          style: Theme.of(
                            context,
                          ).textTheme.bodySmall?.copyWith(color: Colors.grey),
                        ),
                        trailing: const Icon(Icons.open_in_new),
                        onTap: () async {
                          _logEvent('open_quran_app_clicked');
                          await LaunchApp.openApp(
                            androidPackageName:
                                'id.amrabdelhameeed.quranoffline',
                            openStore: true,
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 16),

                    /// APPEARANCE SECTION
                    _buildSectionHeader(context, 'appearance'.tr()),
                    Card(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      child: Column(
                        children: [
                          Showcase(
                            key: _themeKey,
                            title: 'showcase_theme_title'.tr(),
                            description: 'showcase_theme_desc'.tr(),
                            child: SwitchListTile(
                              title: Text('theme'.tr()),
                              subtitle: Text(
                                state.isDarkMode
                                    ? 'dark_mode'.tr()
                                    : 'light_mode'.tr(),
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(color: Colors.grey),
                              ),
                              value: state.isDarkMode,
                              onChanged: (value) {
                                _logEvent(
                                  'theme_changed',
                                  parameters: {
                                    'is_dark_mode': value ? 'true' : 'false',
                                  },
                                );
                                // setState(() {});
                                cubit.toggleTheme(value);
                              },
                              secondary: Icon(
                                state.isDarkMode
                                    ? Icons.dark_mode
                                    : Icons.light_mode,
                                color: colorScheme.primary,
                              ),
                            ),
                          ),
                          Divider(height: 1, indent: 16, endIndent: 16),
                          Showcase(
                            key: _languageKey,
                            title: 'showcase_language_title'.tr(),
                            description: 'showcase_language_desc'.tr(),
                            child: ListTile(
                              leading: Icon(
                                Icons.language,
                                color: colorScheme.primary,
                              ),
                              title: Text('language'.tr()),
                              subtitle: Text(
                                state.isEnglish ? 'English' : 'العربية',
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(color: Colors.grey),
                              ),
                              trailing: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: colorScheme.surfaceContainerHighest,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<String>(
                                    value: state.isEnglish ? 'en' : 'ar',
                                    isDense: true,
                                    items: const [
                                      DropdownMenuItem(
                                        value: 'en',
                                        child: Text('English'),
                                      ),
                                      DropdownMenuItem(
                                        value: 'ar',
                                        child: Text('العربية'),
                                      ),
                                    ],
                                    onChanged: (lang) {
                                      if (lang != null) {
                                        _logEvent(
                                          'language_changed',
                                          parameters: {'language': lang},
                                        );
                                        final isEnglish = lang == 'en';
                                        context.setLocale(Locale(lang));
                                        cubit.toggleLanguage(isEnglish);
                                      }
                                    },
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Divider(height: 1, indent: 16, endIndent: 16),
                          // ── View mode toggle ──────────────────────────
                          StatefulBuilder(
                            builder: (context, setTileState) {
                              final isReels =
                                  AppServicesDBprovider.isReelsView();
                              return SwitchListTile(
                                secondary: Icon(
                                  isReels
                                      ? Icons.view_day_outlined
                                      : Icons.view_stream_outlined,
                                  color: colorScheme.primary,
                                ),
                                title: Text('view_mode'.tr()),
                                subtitle: Text(
                                  isReels
                                      ? 'view_mode_reels'.tr()
                                      : 'view_mode_normal'.tr(),
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(color: Colors.grey),
                                ),
                                value: isReels,
                                onChanged: (value) async {
                                  await AppServicesDBprovider.setReelsView(
                                    value: value,
                                  );
                                  setTileState(() {});
                                  // Navigate immediately — no restart needed
                                  if (context.mounted) {
                                    context.goNamed(
                                      value ? AppRoutes.reels : AppRoutes.home,
                                    );
                                  }
                                },
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    /// QURAN SETTINGS SECTION
                    // _buildSectionHeader(context, 'quran_settings'.tr()),
                    // Card(
                    //   margin: const EdgeInsets.symmetric(
                    //     horizontal: 16,
                    //     vertical: 4,
                    //   ),
                    //   child: Showcase(
                    //     key: _playAyahKey,
                    //     title: 'showcase_play_ayah_title'.tr(),
                    //     description: 'showcase_play_ayah_desc'.tr(),
                    //     child: ListTile(
                    //       leading: StreamBuilder<bool>(
                    //         stream: _ayahPreviewController.stream,
                    //         initialData: false,
                    //         builder: (context, snapshot) {
                    //           final isPlaying = snapshot.data ?? false;

                    //           return IconButton(
                    //             icon: Icon(
                    //               isPlaying
                    //                   ? Icons.stop_circle
                    //                   : Icons.play_circle_filled,
                    //               color: colorScheme.primary,
                    //               size: 30,
                    //             ),
                    //             onPressed: () async {
                    //               if (isPlaying) {
                    //                 _stopAyahPreview();
                    //               } else {
                    //                 await _playAyahPreview();
                    //               }
                    //             },
                    //           );
                    //         },
                    //       ),
                    //       title: Text('play_ayah'.tr()),
                    //       subtitle: Text(
                    //         state.playAyahReciter.isEmpty
                    //             ? 'OFF'.tr()
                    //             : AppLists.reciters.firstWhere(
                    //                     (r) => r['id'] == state.playAyahReciter,
                    //                     orElse: () => {'name': 'OFF'},
                    //                   )['name'] ??
                    //                   'OFF',
                    //         style: Theme.of(
                    //           context,
                    //         ).textTheme.bodySmall?.copyWith(color: Colors.grey),
                    //       ),
                    //       trailing: Container(
                    //         constraints: const BoxConstraints(maxWidth: 140),
                    //         padding: const EdgeInsets.symmetric(
                    //           horizontal: 12,
                    //           vertical: 4,
                    //         ),
                    //         decoration: BoxDecoration(
                    //           color: colorScheme.surfaceContainerHighest,
                    //           borderRadius: BorderRadius.circular(8),
                    //         ),
                    //         child: DropdownButtonHideUnderline(
                    //           child: DropdownButton<String>(
                    //             value: state.playAyahReciter.isEmpty
                    //                 ? 'OFF'
                    //                 : state.playAyahReciter,
                    //             isExpanded: true,
                    //             isDense: true,
                    //             items: [
                    //               DropdownMenuItem(
                    //                 value: 'OFF',
                    //                 child: Text('OFF'.tr()),
                    //               ),
                    //               ...AppLists.reciters.map(
                    //                 (reciter) => DropdownMenuItem(
                    //                   value: reciter['id'],
                    //                   child: Text(
                    //                     reciter['name'] ?? '',
                    //                     maxLines: 2,
                    //                     overflow: TextOverflow.ellipsis,
                    //                   ),
                    //                 ),
                    //               ),
                    //             ],
                    //             onChanged: (value) {
                    //               if (value != null) {
                    //                 _stopAyahPreview(); // stop current preview

                    //                 _logEvent(
                    //                   'ayah_reciter_changed',
                    //                   parameters: {'reciter': value},
                    //                 );
                    //                 cubit.setAyahReciter(value);
                    //                 _playAyahPreview();
                    //               }
                    //             },
                    //           ),
                    //         ),
                    //       ),
                    //     ),
                    //   ),
                    // ),
                    // const SizedBox(height: 16),
                    /// COMMUNITY SUGGESTIONS SECTION
                    _buildSectionHeader(context, 'community'.tr()),
                    Card(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      child: ListTile(
                        leading: Icon(
                          Icons.lightbulb_outline,
                          color: colorScheme.primary,
                        ),
                        title: Text('suggest_zikr_title'.tr()),
                        subtitle: Text(
                          'suggest_zikr_subtitle'.tr(),
                          style: Theme.of(
                            context,
                          ).textTheme.bodySmall?.copyWith(color: Colors.grey),
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () {
                          showDialog(
                            context: context,
                            builder: (context) => const SuggestZikrDialog(),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 16),

                    /// PRAYER CALCULATION SECTION
                    _buildSectionHeader(
                      context,
                      'prayer_calculation_settings'.tr(),
                    ),
                    Card(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      child: Column(
                        children: [
                          ListTile(
                            leading: Icon(
                              Icons.calculate,
                              color: colorScheme.primary,
                            ),
                            title: Text('calculation_method'.tr()),
                            subtitle: Text(
                              _getCalculationMethodName(
                                state.calculationMethod,
                              ).tr(),
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: Colors.grey),
                            ),
                            trailing: Container(
                              constraints: const BoxConstraints(maxWidth: 160),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: colorScheme.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  value: state.calculationMethod,
                                  isExpanded: true,
                                  isDense: true,
                                  items: [
                                    _buildDropdownItem(
                                      'egyptian',
                                      'calculation_egyptian',
                                    ),
                                    _buildDropdownItem(
                                      'karachi',
                                      'calculation_karachi',
                                    ),
                                    _buildDropdownItem(
                                      'isna',
                                      'calculation_isna',
                                    ),
                                    _buildDropdownItem(
                                      'muslim_world_league',
                                      'calculation_mwl',
                                    ),
                                    _buildDropdownItem(
                                      'umm_al_qura',
                                      'calculation_umm_al_qura',
                                    ),
                                    _buildDropdownItem(
                                      'dubai',
                                      'calculation_dubai',
                                    ),
                                    _buildDropdownItem(
                                      'kuwait',
                                      'calculation_kuwait',
                                    ),
                                    _buildDropdownItem(
                                      'qatar',
                                      'calculation_qatar',
                                    ),
                                    _buildDropdownItem(
                                      'singapore',
                                      'calculation_singapore',
                                    ),
                                    _buildDropdownItem(
                                      'morocco',
                                      'calculation_morocco',
                                    ),
                                    _buildDropdownItem(
                                      'moonsighting_committee',
                                      'calculation_moonsighting_committee',
                                    ),
                                    _buildDropdownItem(
                                      'turkiye',
                                      'calculation_turkiye',
                                    ),
                                    _buildDropdownItem(
                                      'tehran',
                                      'calculation_tehran',
                                    ),
                                    // _buildDropdownItem(
                                    //   'other',
                                    //   'calculation_other',
                                    // ),

                                    // Optional (only if different from ISNA in your logic)
                                    _buildDropdownItem(
                                      'north_america',
                                      'calculation_north_america',
                                    ),
                                    // _buildDropdownItem('turkey', 'calculation_turkey'),
                                    // _buildDropdownItem('tehran', 'calculation_tehran'),
                                  ],
                                  onChanged: (value) {
                                    if (value != null) {
                                      _logEvent(
                                        'calculation_method_changed',
                                        parameters: {'method': value},
                                      );
                                      cubit.setCalculationMethod(value);
                                    }
                                  },
                                ),
                              ),
                            ),
                          ),
                          Divider(height: 1, indent: 16, endIndent: 16),
                          ListTile(
                            leading: Icon(
                              Icons.gavel,
                              color: colorScheme.primary,
                            ),
                            title: Text('madhab'.tr()),
                            subtitle: Text(
                              (state.madhab == 'shafi'
                                      ? 'madhab_shafi'
                                      : 'madhab_hanafi')
                                  .tr(),
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: Colors.grey),
                            ),
                            trailing: Container(
                              constraints: const BoxConstraints(maxWidth: 120),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: colorScheme.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  value: state.madhab,
                                  isExpanded: true,
                                  isDense: true,
                                  items: [
                                    _buildDropdownItem('shafi', 'madhab_shafi'),
                                    _buildDropdownItem(
                                      'hanafi',
                                      'madhab_hanafi',
                                    ),
                                  ],
                                  onChanged: (value) {
                                    if (value != null) {
                                      _logEvent(
                                        'madhab_changed',
                                        parameters: {'madhab': value},
                                      );
                                      cubit.setMadhab(value);
                                    }
                                  },
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    /// LOCATION SECTION
                    _buildSectionHeader(context, 'location_settings'.tr()),
                    Card(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      child: Showcase(
                        key: _locationKey,
                        title: 'showcase_location_title'.tr(),
                        description: 'showcase_location_desc'.tr(),
                        child: BlocBuilder<LocationCubit, LocationState>(
                          builder: (context, locationState) {
                            return ListTile(
                              leading: Icon(
                                Icons.location_on,
                                color: colorScheme.primary,
                              ),
                              title: Text('location'.tr()),
                              subtitle: Text(
                                locationState.currentCity ?? 'not_set'.tr(),
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(color: Colors.grey),
                              ),
                              trailing: IconButton(
                                icon: const Icon(Icons.refresh),
                                tooltip: 'update_location'.tr(),
                                onPressed: () {
                                  _logEvent('location_updated');

                                  context.read<LocationCubit>().updateLocation(
                                    fromUserAction: true,
                                  );
                                },
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    /// APP THEME COLOR SECTION
                    // _buildSectionHeader(context, 'appearance_settings'.tr()),
                    // Card(
                    //   margin: const EdgeInsets.symmetric(
                    //     horizontal: 16,
                    //     vertical: 4,
                    //   ),
                    //   child: BlocBuilder<SettingsCubit, SettingsState>(
                    //     builder: (context, state) {
                    //       final currentColor = Color(state.appColor);

                    //       return ListTile(
                    //         leading: Icon(Icons.palette, color: currentColor),
                    //         title: Text('primary_color'.tr()),
                    //         subtitle: Text(
                    //           'customize_app_theme'.tr(),
                    //           style: Theme.of(context).textTheme.bodySmall
                    //               ?.copyWith(color: Colors.grey),
                    //         ),
                    //         trailing: Container(
                    //           width: 24,
                    //           height: 24,
                    //           decoration: BoxDecoration(
                    //             color: currentColor,
                    //             shape: BoxShape.circle,
                    //             border: Border.all(color: Colors.grey.shade300),
                    //           ),
                    //         ),
                    //         onTap: () async {
                    //           final selectedColorValue =
                    //               await showColorPickerDialog(
                    //                 context,
                    //                 initialColor: Color(state.appColor),
                    //               );

                    //           if (selectedColorValue != null) {
                    //             // Update the Cubit (which updates DB and emits new state)
                    //             context.read<SettingsCubit>().setAppColor(
                    //               selectedColorValue.value,
                    //             );

                    //             // Log event if you have analytics
                    //             _logEvent('theme_color_changed');
                    //           }
                    //         },
                    //       );
                    //     },
                    //   ),
                    // ),

                    /// WIDGET SECTION
                    if (!state.isWidgetInstalled) ...[
                      _buildSectionHeader(context, 'home_widget_settings'.tr()),
                      Card(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 4,
                        ),
                        child: Showcase(
                          key: _widgetKey,
                          title: 'showcase_widget_title'.tr(),
                          description: 'showcase_widget_desc'.tr(),
                          child: ListTile(
                            onTap: () {
                              _logEvent('widget_pin_requested');
                              context.read<SettingsCubit>().requestPinWidget();
                            },
                            leading: Icon(
                              Icons.widgets_rounded,
                              color: colorScheme.primary,
                            ),
                            title: Badge(
                              alignment: AlignmentDirectional.topEnd,
                              // largeSize: 2,
                              label: Text("New".tr()),
                              // textColor: colorScheme.primary,
                              child: Text('install_widget_title'.tr()),
                            ),
                            subtitle: Text(
                              'install_widget_desc'.tr(),
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: Colors.grey),
                            ),
                            trailing: IconButton(
                              icon: const Icon(Icons.add_location_alt_outlined),
                              onPressed: () {
                                _logEvent('widget_pin_requested');
                                context
                                    .read<SettingsCubit>()
                                    .requestPinWidget()
                                    .then((value) {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        SnackBar(
                                          content: Text('widget_added'.tr()),
                                          // backgroundColor: Colors.green,
                                        ),
                                      );
                                    });
                              },
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    /// ABOUT SECTION
                    _buildSectionHeader(context, 'about'.tr()),
                    Card(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      child: Column(
                        children: [
                          ListTile(
                            leading: Icon(
                              Icons.ondemand_video_outlined,
                              color: colorScheme.primary,
                            ),
                            title: Text('app_idea_video_title'.tr()),
                            subtitle: Text(
                              'app_idea_video_subtitle'.tr(),
                              style: TextStyle(color: Colors.grey),
                            ),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => _showVideoDialog(context),
                          ),
                          Divider(height: 1, indent: 16, endIndent: 16),
                          ListTile(
                            leading: Icon(
                              Icons.star_rounded,
                              color: colorScheme.primary,
                            ),
                            title: Text('rate_the_app'.tr()),
                            subtitle: Text(
                              'rate_the_app_subtitle'.tr(),
                              style: TextStyle(color: Colors.grey),
                            ),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: _handleReviewRequest,
                          ),
                          Divider(height: 1, indent: 16, endIndent: 16),
                          ListTile(
                            leading: Icon(
                              Icons.share,
                              color: colorScheme.primary,
                            ),
                            title: Text('sadqah_garyah'.tr()),
                            subtitle: Text(
                              'sadkah_desc'.tr(),
                              style: TextStyle(color: Colors.grey),
                            ),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () async {
                              _logEvent('share_app_clicked');
                              final isArabic =
                                  context.locale.languageCode == 'ar';

                              // final sadqah = isArabic
                              //     ? 'صدقة جارية'
                              //     : 'Sadaqa Jariyah';
                              final usingApp = isArabic
                                  ? 'أنا أستخدم'
                                  : 'I am using';
                              final appTitle = isArabic
                                  ? 'إلا ليعبدون'
                                  : 'Ella Lyaabdoon';
                              final downloadPrompt = isArabic
                                  ? 'حمّل التطبيق من متجر بلاي من خلال هذا الرابط:'
                                  : 'Download it from the Play Store with this link:';

                              final result = await SharePlus.instance.share(
                                ShareParams(
                                  text:
                                      // '$sadqah\n\n'
                                      '$usingApp $appTitle\n'
                                      '$downloadPrompt\n'
                                      'https://play.google.com/store/apps/details?id=com.amrabdelhameed.ella_lyaabdoon',
                                  subject: appTitle,
                                ),
                              );

                              if (result.status == ShareResultStatus.success) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('جزاك الله خيراً'),
                                    // backgroundColor: Colors.green,
                                  ),
                                );
                                _logEvent('share_app_success');
                              }
                            },
                          ),
                          Divider(height: 1, indent: 16, endIndent: 16),
                          ListTile(
                            leading: Icon(
                              Icons.code,
                              color: colorScheme.primary,
                            ),
                            title: Text('open_source_title'.tr()),
                            subtitle: Text(
                              'open_source_desc'.tr(),
                              style: TextStyle(color: Colors.grey),
                            ),
                            trailing: const Icon(Icons.open_in_new),
                            onTap: () => _launchUrl(
                              'https://github.com/amrabdelhameeed/ella_lyaabdoon',
                            ),
                          ),
                          Divider(height: 1, indent: 16, endIndent: 16),
                          ListTile(
                            leading: Icon(
                              Icons.favorite,
                              color: colorScheme.primary,
                            ),
                            title: Text('dua_support_title'.tr()),
                            subtitle: Text(
                              'dua_support_desc'.tr(),
                              style: TextStyle(color: Colors.grey),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    /// CONTRIBUTORS SECTION
                    _buildSectionHeader(context, 'contributors'.tr()),
                    Card(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      child: ExpansionTile(
                        title: Text('list_of_contributors'.tr()),
                        leading: Icon(Icons.group, color: colorScheme.primary),
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: colorScheme.primaryContainer,
                                backgroundImage: AssetImage(
                                  'assets/contributors/assem.png',
                                ),
                                // child: Icon(
                                //   Icons.person,
                                //   color: colorScheme.onPrimaryContainer,
                                // ),
                              ),
                              onTap: () {
                                _launchUrl(
                                  'https://www.behance.net/ahmd3assem',
                                );
                                _logEvent('contributor_1_clicked');
                              },
                              title: const Text('أحمد عاصم'),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    /// DATA MANAGEMENT SECTION
                    _buildSectionHeader(context, 'data_management'.tr()),
                    _buildDataManagementCard(context, colorScheme),
                    const SizedBox(height: 24),

                    /// DEVELOPER INFO SECTION
                    _buildSectionHeader(context, 'developer'.tr()),
                    Card(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      child: ExpansionTile(
                        title: Text('developer_info'.tr()),
                        leading: Icon(Icons.person, color: colorScheme.primary),
                        onExpansionChanged: (expanded) {},
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              children: [
                                CircleAvatar(
                                  radius: 48,
                                  backgroundImage: CachedNetworkImageProvider(
                                    'https://avatars.githubusercontent.com/u/53038487?v=4',
                                  ),
                                ),
                                const SizedBox(height: 16),
                                ListTile(
                                  leading: Icon(
                                    Icons.code,
                                    color: colorScheme.primary,
                                  ),
                                  title: const Text('GitHub'),
                                  subtitle: const Text(
                                    'amrabdelhameeed',
                                    style: TextStyle(color: Colors.grey),
                                  ),
                                  trailing: const Icon(Icons.open_in_new),
                                  onTap: () async {
                                    _launchUrl(
                                      'https://github.com/amrabdelhameeed',
                                    );
                                    _logEvent('developer_info_github_clicked');
                                  },
                                ),
                                ListTile(
                                  leading: Icon(
                                    Icons.work,
                                    color: colorScheme.primary,
                                  ),
                                  title: const Text('LinkedIn'),
                                  subtitle: const Text(
                                    'amrabdelhameeed',
                                    style: TextStyle(color: Colors.grey),
                                  ),
                                  trailing: const Icon(Icons.open_in_new),
                                  onTap: () async {
                                    _launchUrl(
                                      'https://www.linkedin.com/in/amrabdelhameeed/',
                                    );
                                    _logEvent(
                                      'developer_info_linkedin_clicked',
                                    );
                                  },
                                ),
                                ListTile(
                                  leading: Icon(
                                    Icons.chat_bubble_outline,
                                    color: colorScheme.primary,
                                  ),
                                  title: const Text('WhatsApp'),
                                  subtitle: Text(
                                    'for_suggestions_and_complaints'.tr(),
                                    style: TextStyle(color: Colors.grey),
                                  ),
                                  trailing: const Icon(Icons.open_in_new),
                                  onTap: () async {
                                    _launchUrl('https://wa.me/201121009270');
                                    _logEvent(
                                      'developer_info_whatsapp_clicked',
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 16, 32, 8),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
          color: Theme.of(context).colorScheme.primary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  DropdownMenuItem<String> _buildDropdownItem(String value, String labelKey) {
    return DropdownMenuItem(
      value: value,
      child: Text(labelKey.tr(), maxLines: 3, overflow: TextOverflow.ellipsis),
    );
  }

  Future<void> _doExport() async {
    _logEvent('export_data_clicked');
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final ok = await DataExportImportService.shareExport();
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      if (!ok) {
        _showSnack('export_failed'.tr());
      }
    } catch (e) {
      if (mounted) Navigator.of(context, rootNavigator: true).pop();
      debugPrint('Export error: $e');
    }
  }

  Future<void> _doImport() async {
    _logEvent('import_data_clicked');

    Navigator.of(context).pop();

    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final result = await DataExportImportService.importFromFile();

      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop();

      if (!result.success) {
        _showSnack('import_failed'.tr());
        return;
      }

      if (result.restoredLocale != null && mounted) {
        await EasyLocalization.of(
          context,
        )!.setLocale(Locale(result.restoredLocale!));
      }

      if (mounted) {
        StreakService.refreshStreakNotifier();
        _logEvent('import_data_success');
        _showSnack('import_success'.tr());
        context.go(AppRoutes.home);
      }
    } catch (e) {
      debugPrint('Import error: $e');
      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop();
        _showSnack('import_failed'.tr());
      }
    }
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _buildDataManagementCard(
    BuildContext context,
    ColorScheme colorScheme,
  ) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Column(
        children: [
          ListTile(
            leading: Icon(Icons.upload_file, color: colorScheme.primary),
            title: Text('export_data'.tr()),
            subtitle: Text(
              'export_data_desc'.tr(),
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: Colors.grey),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: _doExport,
          ),

          const Divider(height: 1, indent: 16, endIndent: 16),

          ListTile(
            leading: Icon(Icons.download, color: colorScheme.primary),
            title: Text('import_data'.tr()),
            subtitle: Text(
              'import_data_desc'.tr(),
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: Colors.grey),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => showDialog(
              context: context,
              builder: (dialogCtx) => AlertDialog(
                title: Text('import_data'.tr()),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('import_warning'.tr()),
                    const SizedBox(height: 12),
                    Text(
                      'backup_includes'.tr(),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(dialogCtx).pop(),
                    child: Text('cancel'.tr()),
                  ),
                  FilledButton(
                    onPressed: _doImport,
                    child: Text('confirm_import'.tr()),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _getCalculationMethodName(String method) {
    switch (method) {
      case 'karachi':
        return 'calculation_karachi';
      case 'isna':
        return 'calculation_isna';
      case 'muslim_world_league':
        return 'calculation_mwl';
      case 'umm_al_qura':
        return 'calculation_umm_al_qura';
      case 'dubai':
        return 'calculation_dubai';
      case 'kuwait':
        return 'calculation_kuwait';
      case 'qatar':
        return 'calculation_qatar';
      case 'singapore':
        return 'calculation_singapore';
      case 'egyptian':
      default:
        return 'calculation_egyptian';
    }
  }
}
