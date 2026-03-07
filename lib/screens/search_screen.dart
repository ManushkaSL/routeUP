import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

import 'leaderboard_screen.dart';
import 'login_screen.dart';
import 'notifications_screen.dart';
import 'profile_screen.dart';

class SearchScreen extends StatefulWidget {
  final bool isLoggedIn;
  final String? userAvatarUrl;

  const SearchScreen({super.key, this.isLoggedIn = false, this.userAvatarUrl});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen>
    with TickerProviderStateMixin {
  // Search field controllers
  final TextEditingController _fromController = TextEditingController();
  final TextEditingController _toController = TextEditingController();
  final TextEditingController _routeController = TextEditingController();

  // Focus nodes
  final FocusNode _fromFocus = FocusNode();
  final FocusNode _toFocus = FocusNode();
  final FocusNode _routeFocus = FocusNode();

  // Which field is active for suggestions
  _ActiveField? _activeField;

  List<String> _suggestions = [];
  int _selectedNavIndex = 0;

  // Auth state (mirrors widget props but can update after login)
  late bool _isLoggedIn;
  late String? _userAvatarUrl;

  // Form validation
  bool _fromError = false;
  bool _toError = false;

  late final List<AnimationController> _navControllers;
  late final AnimationController _searchAnimController;

  final List<_NavItem> _navItems = [
    _NavItem(label: 'Home', animation: 'assets/icons/Home.json'),
    _NavItem(label: 'Notifications', animation: 'assets/icons/Speaker.json'),
    _NavItem(label: 'Leaderboard', animation: 'assets/icons/Signal Icon.json'),
    _NavItem(
      label: 'Profile',
      animation: 'assets/icons/Face Scanner Icon.json',
    ),
  ];

  // Mock data
  final List<String> _locationData = [
    'Colombo Fort',
    'Kandy',
    'Galle',
    'Jaffna',
    'Negombo',
    'Matara',
    'Nugegoda',
    'Pettah',
    'Kurunegala',
    'Anuradhapura',
    'Dehiwala',
    'Maradana',
    'Moratuwa',
    'Ratnapura',
    'Badulla',
    'Trincomalee',
    'Batticaloa',
    'Vavuniya',
    'Polonnaruwa',
    'Hambantota',
  ];

  final List<String> _routeData = [
    '120',
    '187',
    '400',
    '15',
    '138',
    '99',
    '176',
    '2',
    '4',
    '6',
    '48',
    '57',
    '101',
    '155',
  ];

  @override
  void initState() {
    super.initState();

    _isLoggedIn = widget.isLoggedIn;
    _userAvatarUrl = widget.userAvatarUrl;

    _navControllers = List.generate(
      _navItems.length,
      (i) => AnimationController(vsync: this),
    );
    _searchAnimController = AnimationController(vsync: this);

    // From field listener
    _fromFocus.addListener(() {
      setState(() {
        if (_fromFocus.hasFocus) {
          _activeField = _ActiveField.from;
          _updateSuggestions(_fromController.text, isRoute: false);
        } else if (_activeField == _ActiveField.from) {
          _activeField = null;
          _suggestions = [];
        }
      });
    });

    // To field listener
    _toFocus.addListener(() {
      setState(() {
        if (_toFocus.hasFocus) {
          _activeField = _ActiveField.to;
          _updateSuggestions(_toController.text, isRoute: false);
        } else if (_activeField == _ActiveField.to) {
          _activeField = null;
          _suggestions = [];
        }
      });
    });

    // Route field listener
    _routeFocus.addListener(() {
      setState(() {
        if (_routeFocus.hasFocus) {
          _activeField = _ActiveField.route;
          _updateSuggestions(_routeController.text, isRoute: true);
        } else if (_activeField == _ActiveField.route) {
          _activeField = null;
          _suggestions = [];
        }
      });
    });

    _fromController.addListener(() {
      if (_activeField == _ActiveField.from) {
        _updateSuggestions(_fromController.text, isRoute: false);
      }
      if (_fromError && _fromController.text.isNotEmpty) {
        setState(() => _fromError = false);
      }
    });

    _toController.addListener(() {
      if (_activeField == _ActiveField.to) {
        _updateSuggestions(_toController.text, isRoute: false);
      }
      if (_toError && _toController.text.isNotEmpty) {
        setState(() => _toError = false);
      }
    });

    _routeController.addListener(() {
      if (_activeField == _ActiveField.route) {
        _updateSuggestions(_routeController.text, isRoute: true);
      }
    });
  }

  void _updateSuggestions(String query, {required bool isRoute}) {
    final q = query.trim().toLowerCase();
    final source = isRoute ? _routeData : _locationData;
    setState(() {
      _suggestions = q.isEmpty
          ? source.take(6).toList()
          : source.where((s) => s.toLowerCase().contains(q)).toList();
    });
  }

  void _onSuggestionTap(String value) {
    switch (_activeField) {
      case _ActiveField.from:
        _fromController.text = value;
        _fromFocus.unfocus();
        break;
      case _ActiveField.to:
        _toController.text = value;
        _toFocus.unfocus();
        break;
      case _ActiveField.route:
        _routeController.text = value;
        _routeFocus.unfocus();
        break;
      case null:
        break;
    }
    setState(() {
      _activeField = null;
      _suggestions = [];
    });
  }

  void _swapLocations() {
    final temp = _fromController.text;
    _fromController.text = _toController.text;
    _toController.text = temp;
  }

  bool _validateAndSearch() {
    final fromEmpty = _fromController.text.trim().isEmpty;
    final toEmpty = _toController.text.trim().isEmpty;
    setState(() {
      _fromError = fromEmpty;
      _toError = toEmpty;
    });
    if (!fromEmpty && !toEmpty) {
      _performSearch();
      return true;
    }
    return false;
  }

  // ── Search results state ──
  List<_BusResult> _searchResults = [];
  bool _hasSearched = false;
  bool _isSearchExpanded = true;

  void _clearSearch() {
    setState(() {
      _fromController.clear();
      _toController.clear();
      _routeController.clear();
      _searchResults = [];
      _hasSearched = false;
      _isSearchExpanded = true;
      _fromError = false;
      _toError = false;
      _activeField = null;
      _suggestions = [];
    });
  }

  void _performSearch() {
    final from = _fromController.text.trim().toLowerCase();
    final to = _toController.text.trim().toLowerCase();

    // Dummy data for Jaffna ↔ Colombo routes
    final jaffnaColomboDummies = [
      _BusResult(
        routeNumber: '15',
        busName: 'Lanka Ashok Leyland',
        from: 'Jaffna',
        to: 'Colombo Fort',
        startTime: '06:00 AM',
        endTime: '05:00 PM',
        startDate: 'Today',
        endDate: 'Today',
        isOnJourney: true,
        currentLat: 8.9231,
        currentLng: 80.4525,
      ),
      _BusResult(
        routeNumber: '15',
        busName: 'CTB Express',
        from: 'Jaffna',
        to: 'Colombo Fort',
        startTime: '08:30 AM',
        endTime: '07:30 PM',
        startDate: 'Today',
        endDate: 'Today',
        isOnJourney: true,
        currentLat: 9.1021,
        currentLng: 80.1953,
      ),
      _BusResult(
        routeNumber: '15',
        busName: 'Night Rider Express',
        from: 'Jaffna',
        to: 'Colombo Fort',
        startTime: '09:00 PM',
        endTime: '08:00 AM',
        startDate: 'Today',
        endDate: 'Tomorrow',
        isOnJourney: false,
        currentLat: 9.6615,
        currentLng: 80.0255,
      ),
      _BusResult(
        routeNumber: '16',
        busName: 'Rajarata Express',
        from: 'Jaffna',
        to: 'Colombo Fort',
        startTime: '10:00 PM',
        endTime: '09:00 AM',
        startDate: 'Today',
        endDate: 'Tomorrow',
        isOnJourney: false,
        currentLat: 9.6615,
        currentLng: 80.0255,
      ),
    ];

    final colomboJaffnaDummies = [
      _BusResult(
        routeNumber: '15',
        busName: 'Lanka Ashok Leyland',
        from: 'Colombo Fort',
        to: 'Jaffna',
        startTime: '05:30 AM',
        endTime: '04:30 PM',
        startDate: 'Today',
        endDate: 'Today',
        isOnJourney: true,
        currentLat: 8.5874,
        currentLng: 81.2152,
      ),
      _BusResult(
        routeNumber: '15',
        busName: 'CTB Express',
        from: 'Colombo Fort',
        to: 'Jaffna',
        startTime: '07:00 AM',
        endTime: '06:00 PM',
        startDate: 'Today',
        endDate: 'Today',
        isOnJourney: true,
        currentLat: 7.8731,
        currentLng: 80.6517,
      ),
      _BusResult(
        routeNumber: '16',
        busName: 'Northern Star',
        from: 'Colombo Fort',
        to: 'Jaffna',
        startTime: '08:30 PM',
        endTime: '07:30 AM',
        startDate: 'Today',
        endDate: 'Tomorrow',
        isOnJourney: false,
        currentLat: 6.9271,
        currentLng: 79.8612,
      ),
      _BusResult(
        routeNumber: '17',
        busName: 'Midnight Express',
        from: 'Colombo Fort',
        to: 'Jaffna',
        startTime: '10:30 PM',
        endTime: '09:30 AM',
        startDate: 'Today',
        endDate: 'Tomorrow',
        isOnJourney: false,
        currentLat: 6.9271,
        currentLng: 79.8612,
      ),
    ];

    List<_BusResult> results = [];

    final isJaffnaToColombo =
        (from.contains('jaffna') &&
        (to.contains('colombo') || to.contains('fort')));
    final isColombToJaffna =
        ((from.contains('colombo') || from.contains('fort')) &&
        to.contains('jaffna'));

    if (isJaffnaToColombo) {
      results = jaffnaColomboDummies;
    } else if (isColombToJaffna) {
      results = colomboJaffnaDummies;
    }

    // Filter by route number if provided
    final routeFilter = _routeController.text.trim();
    if (routeFilter.isNotEmpty) {
      results = results
          .where((r) => r.routeNumber.contains(routeFilter))
          .toList();
    }

    setState(() {
      _searchResults = results;
      _hasSearched = true;
      _isSearchExpanded = false;
      _activeField = null;
      _suggestions = [];
    });
  }

  @override
  void dispose() {
    for (final c in _navControllers) c.dispose();
    _searchAnimController.dispose();
    _fromController.dispose();
    _toController.dispose();
    _routeController.dispose();
    _fromFocus.dispose();
    _toFocus.dispose();
    _routeFocus.dispose();
    super.dispose();
  }

  /// Called when tapping the avatar in the AppBar OR the Profile nav tab.
  /// - Not logged in → push LoginScreen, await result, update state.
  /// - Logged in      → go straight to the Profile tab.
  Future<void> _navigateToLoginOrProfile() async {
    if (!_isLoggedIn) {
      final result = await Navigator.of(
        context,
      ).push<bool>(MaterialPageRoute(builder: (_) => const LoginScreen()));
      if (result == true && mounted) {
        setState(() {
          _isLoggedIn = true;
          _selectedNavIndex = 3; // jump to Profile tab after login
        });
      }
    } else {
      setState(() => _selectedNavIndex = 3);
    }
  }

  void _onNavTap(int index) {
    // Profile tab requires login
    if (index == 3) {
      _navigateToLoginOrProfile();
      return;
    }
    setState(() => _selectedNavIndex = index);
    final controller = _navControllers[index];
    controller.reset();
    controller.forward();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FB),
      extendBody: true,
      extendBodyBehindAppBar: true,
      appBar: PreferredSize(
        preferredSize: Size.zero,
        child: AppBar(backgroundColor: Colors.transparent, elevation: 0),
      ),
      body: _buildBody(),
      bottomNavigationBar: Builder(
        builder: (context) {
          final sw = MediaQuery.of(context).size.width;
          final sh = MediaQuery.of(context).size.height;
          return Padding(
            padding: EdgeInsets.fromLTRB(sw * 0.05, 0, sw * 0.05, sh * 0.032),
            child: Container(
              height: sh * 0.088,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(sw * 0.07),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF1E5FAD).withOpacity(0.12),
                    blurRadius: 24,
                    spreadRadius: 0,
                    offset: const Offset(0, 8),
                  ),
                  BoxShadow(
                    color: Colors.black.withOpacity(0.06),
                    blurRadius: 12,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(sw * 0.07),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: List.generate(_navItems.length, (index) {
                    final item = _navItems[index];
                    final isSelected = _selectedNavIndex == index;
                    return GestureDetector(
                      onTap: () => _onNavTap(index),
                      behavior: HitTestBehavior.opaque,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: EdgeInsets.symmetric(
                          horizontal: sw * 0.035,
                          vertical: sh * 0.01,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? const Color(0xFF1E5FAD).withOpacity(0.1)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(sw * 0.045),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: sw * 0.07,
                              height: sw * 0.07,
                              child: Lottie.asset(
                                item.animation,
                                controller: _navControllers[index],
                                onLoaded: (composition) {
                                  _navControllers[index].duration =
                                      composition.duration;
                                },
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) => Icon(
                                  _fallbackIcon(index),
                                  color: isSelected
                                      ? const Color(0xFF1E5FAD)
                                      : const Color(0xFFADB5C8),
                                  size: sw * 0.055,
                                ),
                              ),
                            ),
                            SizedBox(height: sh * 0.004),
                            AnimatedDefaultTextStyle(
                              duration: const Duration(milliseconds: 200),
                              style: TextStyle(
                                fontSize: sw * 0.026,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w400,
                                color: isSelected
                                    ? const Color(0xFF1E5FAD)
                                    : const Color(0xFFADB5C8),
                              ),
                              child: Text(item.label),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildBody() {
    switch (_selectedNavIndex) {
      case 1:
        return const NotificationsScreen();
      case 2:
        return const LeaderboardScreen();
      case 3:
        // Only show ProfileScreen if actually logged in;
        // _navigateToLoginOrProfile handles the redirect otherwise.
        return _isLoggedIn ? const ProfileScreen() : _buildHomeContent();
      case 0:
      default:
        return _buildHomeContent();
    }
  }

  Widget _buildHomeContent() {
    final mq = MediaQuery.of(context);
    final sw = mq.size.width; // screen width
    final sh = mq.size.height; // screen height
    final st = mq.padding.top; // status bar height

    // ── Responsive sizing tokens ──
    final hPad = sw * 0.05;
    final appBarTop = st + sh * 0.012;
    final appBarH = sh * 0.072;
    final gapBetween = sh * 0.018;
    final searchTop = appBarTop + appBarH + gapBetween;
    final contentTopPad = _isSearchExpanded
        ? searchTop + sh * 0.34
        : searchTop + sh * 0.1;
    final navBottomPad = sh * 0.13;

    return Stack(
      children: [
        // ── Main scrollable content ──
        Positioned.fill(
          child: (_suggestions.isNotEmpty && _activeField != null)
              // Autocomplete suggestions
              ? ListView.separated(
                  padding: EdgeInsets.only(
                    left: hPad,
                    right: hPad,
                    top: contentTopPad,
                    bottom: navBottomPad,
                  ),
                  itemCount: _suggestions.length,
                  separatorBuilder: (_, __) => SizedBox(height: sh * 0.01),
                  itemBuilder: (context, i) {
                    final s = _suggestions[i];
                    final isRoute = _activeField == _ActiveField.route;
                    return GestureDetector(
                      onTap: () => _onSuggestionTap(s),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: sw * 0.035,
                          vertical: sh * 0.016,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(sw * 0.035),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.04),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: sw * 0.09,
                              height: sw * 0.09,
                              decoration: BoxDecoration(
                                color: isRoute
                                    ? const Color(0xFFFFF3E0)
                                    : const Color(0xFFEBF2FF),
                                borderRadius: BorderRadius.circular(sw * 0.025),
                              ),
                              child: Icon(
                                isRoute
                                    ? Icons.directions_bus_rounded
                                    : Icons.location_on_rounded,
                                color: isRoute
                                    ? const Color(0xFFE65100)
                                    : const Color(0xFF1E5FAD),
                                size: sw * 0.045,
                              ),
                            ),
                            SizedBox(width: sw * 0.03),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    isRoute ? 'Route $s' : s,
                                    style: TextStyle(
                                      fontSize: sw * 0.037,
                                      fontWeight: FontWeight.w500,
                                      color: const Color(0xFF1A1A2E),
                                    ),
                                  ),
                                  if (!isRoute)
                                    Text(
                                      'Sri Lanka',
                                      style: TextStyle(
                                        fontSize: sw * 0.029,
                                        color: const Color(0xFFADB5C8),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            Icon(
                              Icons.north_west_rounded,
                              size: sw * 0.038,
                              color: const Color(0xFFCCD3E0),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                )
              // Search results
              : _hasSearched
              ? _searchResults.isEmpty
                    ? SingleChildScrollView(
                        padding: EdgeInsets.only(
                          top: contentTopPad,
                          bottom: navBottomPad,
                        ),
                        child: Center(
                          child: Column(
                            children: [
                              SizedBox(height: sh * 0.04),
                              Icon(
                                Icons.search_off_rounded,
                                size: sw * 0.15,
                                color: const Color(0xFFCBD5E8),
                              ),
                              SizedBox(height: sh * 0.02),
                              Text(
                                'No routes found',
                                style: TextStyle(
                                  fontSize: sw * 0.042,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF1A3C6E),
                                ),
                              ),
                              SizedBox(height: sh * 0.008),
                              Text(
                                'Try a different route or date',
                                style: TextStyle(
                                  fontSize: sw * 0.034,
                                  color: const Color(0xFF8E9BB5),
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: EdgeInsets.only(
                          left: hPad,
                          right: hPad,
                          top: contentTopPad,
                          bottom: navBottomPad,
                        ),
                        itemCount: _searchResults.length,
                        separatorBuilder: (_, __) =>
                            SizedBox(height: sh * 0.015),
                        itemBuilder: (context, i) =>
                            _buildBusResultCard(_searchResults[i], sw, sh),
                      )
              // Initial empty state
              : SingleChildScrollView(
                  padding: EdgeInsets.only(
                    top: contentTopPad,
                    bottom: navBottomPad,
                  ),
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Lottie.asset(
                          'assets/animations/Bus Transport.json',
                          width: sw * 0.45,
                          height: sw * 0.45,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => Icon(
                            Icons.directions_bus_rounded,
                            color: const Color(0xFF1E5FAD),
                            size: sw * 0.18,
                          ),
                        ),
                        SizedBox(height: sh * 0.02),
                        Text(
                          'Plan your journey',
                          style: TextStyle(
                            fontSize: sw * 0.042,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF1A3C6E),
                          ),
                        ),
                        SizedBox(height: sh * 0.008),
                        Text(
                          'Enter your start and destination\nto find the best routes',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: sw * 0.034,
                            color: const Color(0xFF8E9BB5),
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
        ),

        // ── Floating AppBar ──
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(hPad, sh * 0.012, hPad, 0),
              child: Container(
                height: appBarH,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(sw * 0.055),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF1E5FAD).withOpacity(0.12),
                      blurRadius: 24,
                      spreadRadius: 0,
                      offset: const Offset(0, 8),
                    ),
                    BoxShadow(
                      color: Colors.black.withOpacity(0.06),
                      blurRadius: 12,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                padding: EdgeInsets.symmetric(horizontal: sw * 0.04),
                child: Row(
                  children: [
                    Image.asset(
                      'assets/images/routeUP_logo.png',
                      width: sw * 0.07,
                      height: sw * 0.07,
                      errorBuilder: (_, __, ___) => Icon(
                        Icons.directions_bus_rounded,
                        color: const Color(0xFF1E5FAD),
                        size: sw * 0.065,
                      ),
                    ),
                    SizedBox(width: sw * 0.02),
                    Text(
                      'RouteUP',
                      style: TextStyle(
                        color: const Color(0xFF1A3C6E),
                        fontSize: sw * 0.048,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.2,
                      ),
                    ),
                    const Spacer(),
                    // ── FIX: removed duplicate GestureDetector block,
                    //    kept only the correct one using widget.isLoggedIn
                    //    and widget.userAvatarUrl ──
                    GestureDetector(
                      onTap: _navigateToLoginOrProfile,
                      behavior: HitTestBehavior.opaque,
                      child: _isLoggedIn
                          ? CircleAvatar(
                              radius: sw * 0.043,
                              backgroundColor: const Color(0xFF1E5FAD),
                              backgroundImage: _userAvatarUrl != null
                                  ? NetworkImage(_userAvatarUrl!)
                                  : null,
                              child: _userAvatarUrl == null
                                  ? Icon(
                                      Icons.person,
                                      color: Colors.white,
                                      size: sw * 0.045,
                                    )
                                  : null,
                            )
                          : CircleAvatar(
                              radius: sw * 0.043,
                              backgroundColor: const Color(0xFFEBF2FF),
                              child: Icon(
                                Icons.person_outline_rounded,
                                color: const Color(0xFF1E5FAD),
                                size: sw * 0.05,
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),

        // ── Floating Search Card (collapsible) ──
        Positioned(
          left: hPad,
          right: hPad,
          top: searchTop,
          child: GestureDetector(
            onVerticalDragEnd: (details) {
              // Swipe down to expand, swipe up to collapse
              if (details.primaryVelocity != null) {
                if (details.primaryVelocity! > 200 && !_isSearchExpanded) {
                  setState(() => _isSearchExpanded = true);
                } else if (details.primaryVelocity! < -200 &&
                    _isSearchExpanded) {
                  setState(() => _isSearchExpanded = false);
                }
              }
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 320),
              curve: Curves.easeInOut,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(sw * 0.06),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF1E5FAD).withOpacity(0.13),
                    blurRadius: 28,
                    spreadRadius: 0,
                    offset: const Offset(0, 8),
                  ),
                  BoxShadow(
                    color: Colors.black.withOpacity(0.07),
                    blurRadius: 14,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // ── Collapsed pill: shows From → To + expand button ──
                  if (!_isSearchExpanded)
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: sw * 0.04,
                        vertical: sh * 0.014,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.circle,
                            size: sw * 0.022,
                            color: const Color(0xFF1E5FAD),
                          ),
                          SizedBox(width: sw * 0.015),
                          Expanded(
                            child: Text(
                              _fromController.text.isEmpty
                                  ? 'From'
                                  : _fromController.text,
                              style: TextStyle(
                                fontSize: sw * 0.034,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF1A1A2E),
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: sw * 0.02,
                            ),
                            child: Icon(
                              Icons.arrow_forward_rounded,
                              size: sw * 0.038,
                              color: const Color(0xFFADB5C8),
                            ),
                          ),
                          Icon(
                            Icons.location_on_rounded,
                            size: sw * 0.026,
                            color: const Color(0xFF2ECC71),
                          ),
                          SizedBox(width: sw * 0.01),
                          Expanded(
                            child: Text(
                              _toController.text.isEmpty
                                  ? 'To'
                                  : _toController.text,
                              style: TextStyle(
                                fontSize: sw * 0.034,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF1A1A2E),
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          SizedBox(width: sw * 0.02),
                          // Expand button
                          GestureDetector(
                            onTap: () =>
                                setState(() => _isSearchExpanded = true),
                            child: Container(
                              width: sw * 0.09,
                              height: sw * 0.09,
                              decoration: BoxDecoration(
                                color: const Color(0xFFEBF2FF),
                                borderRadius: BorderRadius.circular(sw * 0.025),
                              ),
                              child: Icon(
                                Icons.expand_more_rounded,
                                color: const Color(0xFF1E5FAD),
                                size: sw * 0.05,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                  // ── Expanded full form ──
                  if (_isSearchExpanded)
                    Padding(
                      padding: EdgeInsets.all(sw * 0.04),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // From & To fields with swap button
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: EdgeInsets.only(
                                  top: sh * 0.016,
                                  right: sw * 0.025,
                                ),
                                child: _buildConnectorLine(),
                              ),
                              Expanded(
                                child: Column(
                                  children: [
                                    _buildLocationField(
                                      controller: _fromController,
                                      focusNode: _fromFocus,
                                      hintText: 'From? (start location)',
                                      hasError: _fromError,
                                      errorText: 'Start location is required',
                                      isRequired: true,
                                    ),
                                    SizedBox(height: sh * 0.01),
                                    _buildLocationField(
                                      controller: _toController,
                                      focusNode: _toFocus,
                                      hintText: 'To? (destination)',
                                      hasError: _toError,
                                      errorText: 'Destination is required',
                                      isRequired: true,
                                    ),
                                  ],
                                ),
                              ),
                              Padding(
                                padding: EdgeInsets.only(
                                  top: sh * 0.01,
                                  left: sw * 0.02,
                                ),
                                child: _buildSwapButton(),
                              ),
                            ],
                          ),

                          SizedBox(height: sh * 0.014),

                          // Divider with "Optional" label
                          Row(
                            children: [
                              Expanded(
                                child: Container(
                                  height: 1,
                                  color: const Color(0xFFEBEFF8),
                                ),
                              ),
                              SizedBox(width: sw * 0.02),
                              Text(
                                'Route No. (optional)',
                                style: TextStyle(
                                  fontSize: sw * 0.028,
                                  color: const Color(0xFFADB5C8),
                                  fontWeight: FontWeight.w500,
                                  letterSpacing: 0.3,
                                ),
                              ),
                              SizedBox(width: sw * 0.02),
                              Expanded(
                                child: Container(
                                  height: 1,
                                  color: const Color(0xFFEBEFF8),
                                ),
                              ),
                            ],
                          ),

                          SizedBox(height: sh * 0.014),

                          // Route number + Search + Clear buttons
                          Row(
                            children: [
                              Expanded(child: _buildRouteField()),
                              SizedBox(width: sw * 0.025),
                              _buildSearchButton(),
                              AnimatedSize(
                                duration: const Duration(milliseconds: 280),
                                curve: Curves.easeInOut,
                                child: _hasSearched
                                    ? Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          SizedBox(width: sw * 0.02),
                                          GestureDetector(
                                            onTap: _clearSearch,
                                            child: Container(
                                              width: sw * 0.11,
                                              height: sw * 0.11,
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFFFEBEE),
                                                borderRadius:
                                                    BorderRadius.circular(
                                                      sw * 0.035,
                                                    ),
                                              ),
                                              child: Icon(
                                                Icons.close_rounded,
                                                color: const Color(0xFFE53935),
                                                size: sw * 0.055,
                                              ),
                                            ),
                                          ),
                                        ],
                                      )
                                    : const SizedBox.shrink(),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  // Vertical connector line with origin dot, line, and destination dot
  Widget _buildConnectorLine() {
    return SizedBox(
      width: 16,
      height: 94,
      child: CustomPaint(painter: _ConnectorPainter()),
    );
  }

  Widget _buildSwapButton() {
    return GestureDetector(
      onTap: _swapLocations,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: const Color(0xFFEBF2FF),
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Icon(
          Icons.swap_vert_rounded,
          color: Color(0xFF1E5FAD),
          size: 20,
        ),
      ),
    );
  }

  Widget _buildLocationField({
    required TextEditingController controller,
    required FocusNode focusNode,
    required String hintText,
    required bool hasError,
    required String errorText,
    required bool isRequired,
  }) {
    final isFocused = focusNode.hasFocus;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            color: const Color(0xFFF4F6FB),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: hasError
                  ? const Color(0xFFE53935)
                  : isFocused
                  ? const Color(0xFF1E5FAD)
                  : const Color(0xFFDDE3EF),
              width: 1.5,
            ),
          ),
          child: TextField(
            controller: controller,
            focusNode: focusNode,
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w500,
              color: Color(0xFF1A1A2E),
            ),
            decoration: InputDecoration(
              hintText: hintText,
              hintStyle: const TextStyle(
                color: Color(0xFFADB5C8),
                fontSize: 13.5,
                fontWeight: FontWeight.w400,
              ),
              suffixIcon: controller.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(
                        Icons.clear_rounded,
                        color: Color(0xFFADB5C8),
                        size: 16,
                      ),
                      onPressed: () {
                        controller.clear();
                        focusNode.requestFocus();
                      },
                    )
                  : null,
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
            ),
          ),
        ),
        if (hasError)
          Padding(
            padding: const EdgeInsets.only(left: 4, top: 3),
            child: Text(
              errorText,
              style: const TextStyle(
                fontSize: 11,
                color: Color(0xFFE53935),
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildRouteField() {
    final isFocused = _routeFocus.hasFocus;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F6FB),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isFocused ? const Color(0xFF1E5FAD) : const Color(0xFFDDE3EF),
          width: 1.5,
        ),
      ),
      child: TextField(
        controller: _routeController,
        focusNode: _routeFocus,
        keyboardType: TextInputType.number,
        style: const TextStyle(
          fontSize: 14.5,
          fontWeight: FontWeight.w500,
          color: Color(0xFF1A1A2E),
        ),
        decoration: InputDecoration(
          hintText: 'Route number (e.g. 120)',
          hintStyle: const TextStyle(
            color: Color(0xFFADB5C8),
            fontSize: 13.5,
            fontWeight: FontWeight.w400,
          ),
          prefixIcon: const Icon(
            Icons.tag_rounded,
            color: Color(0xFFADB5C8),
            size: 18,
          ),
          suffixIcon: _routeController.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(
                    Icons.clear_rounded,
                    color: Color(0xFFADB5C8),
                    size: 16,
                  ),
                  onPressed: () {
                    _routeController.clear();
                    _routeFocus.requestFocus();
                  },
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 4,
            vertical: 12,
          ),
        ),
      ),
    );
  }

  Widget _buildSearchButton() {
    return GestureDetector(
      onTap: () {
        FocusScope.of(context).unfocus();
        _searchAnimController.reset();
        _searchAnimController.forward();
        _validateAndSearch();
      },
      child: SizedBox(
        width: 48,
        height: 48,
        child: Center(
          child: SizedBox(
            width: 42,
            height: 42,
            child: Lottie.asset(
              'assets/icons/Research Icon.json',
              controller: _searchAnimController,
              onLoaded: (composition) {
                _searchAnimController.duration = composition.duration;
              },
              fit: BoxFit.contain,
              delegates: LottieDelegates(
                values: [
                  ValueDelegate.colorFilter(
                    ['**'],
                    value: const ColorFilter.mode(
                      Color(0xFF1E5FAD),
                      BlendMode.srcIn,
                    ),
                  ),
                ],
              ),
              errorBuilder: (_, __, ___) => const Icon(
                Icons.search_rounded,
                color: Color(0xFF1E5FAD),
                size: 32,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBusResultCard(_BusResult bus, double sw, double sh) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(sw * 0.045),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1E5FAD).withOpacity(0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Left: Bus image strip ──
            ClipRRect(
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(sw * 0.045),
                bottomLeft: Radius.circular(sw * 0.045),
              ),
              child: Container(
                width: sw * 0.22,
                color: const Color(0xFFEBF2FF),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(height: sh * 0.015),
                    Icon(
                      Icons.directions_bus_rounded,
                      color: const Color(0xFF1E5FAD),
                      size: sw * 0.12,
                    ),
                    SizedBox(height: sh * 0.008),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: sw * 0.02,
                        vertical: sh * 0.004,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E5FAD),
                        borderRadius: BorderRadius.circular(sw * 0.02),
                      ),
                      child: Text(
                        'No. ${bus.routeNumber}',
                        style: TextStyle(
                          fontSize: sw * 0.026,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    SizedBox(height: sh * 0.015),
                  ],
                ),
              ),
            ),

            // ── Right: Info ──
            Expanded(
              child: Padding(
                padding: EdgeInsets.all(sw * 0.035),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // From → To in one row
                    Row(
                      children: [
                        Icon(
                          Icons.circle,
                          size: sw * 0.018,
                          color: const Color(0xFF1E5FAD),
                        ),
                        SizedBox(width: sw * 0.012),
                        Expanded(
                          child: Text(
                            bus.from,
                            style: TextStyle(
                              fontSize: sw * 0.03,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF1A1A2E),
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: sw * 0.015),
                          child: Icon(
                            Icons.arrow_forward_rounded,
                            size: sw * 0.034,
                            color: const Color(0xFFADB5C8),
                          ),
                        ),
                        Icon(
                          Icons.location_on_rounded,
                          size: sw * 0.022,
                          color: const Color(0xFF2ECC71),
                        ),
                        SizedBox(width: sw * 0.008),
                        Expanded(
                          child: Text(
                            bus.to,
                            style: TextStyle(
                              fontSize: sw * 0.03,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF1A1A2E),
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: sh * 0.008),

                    // Times & Dates row
                    Row(
                      children: [
                        _infoChip(
                          Icons.access_time_rounded,
                          '${bus.startTime} → ${bus.endTime}',
                          sw,
                          sh,
                        ),
                      ],
                    ),
                    SizedBox(height: sh * 0.005),
                    Row(
                      children: [
                        _infoChip(
                          Icons.calendar_today_rounded,
                          '${bus.startDate}${bus.endDate != bus.startDate ? " → ${bus.endDate}" : ""}',
                          sw,
                          sh,
                        ),
                      ],
                    ),

                    SizedBox(height: sh * 0.012),

                    // Bottom row: status badge + live location button
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Status badge
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: sw * 0.025,
                            vertical: sh * 0.005,
                          ),
                          decoration: BoxDecoration(
                            color: bus.isOnJourney
                                ? const Color(0xFFE8FAF0)
                                : const Color(0xFFFFF3E0),
                            borderRadius: BorderRadius.circular(sw * 0.04),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: sw * 0.018,
                                height: sw * 0.018,
                                decoration: BoxDecoration(
                                  color: bus.isOnJourney
                                      ? const Color(0xFF2ECC71)
                                      : const Color(0xFFE65100),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              SizedBox(width: sw * 0.015),
                              Text(
                                bus.isOnJourney ? 'On Journey' : 'Not Started',
                                style: TextStyle(
                                  fontSize: sw * 0.026,
                                  fontWeight: FontWeight.w600,
                                  color: bus.isOnJourney
                                      ? const Color(0xFF27AE60)
                                      : const Color(0xFFE65100),
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Live location button
                        GestureDetector(
                          onTap: () => _showLiveLocationPopup(bus),
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: sw * 0.03,
                              vertical: sh * 0.007,
                            ),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF2370D5), Color(0xFF1A3C6E)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(sw * 0.04),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(
                                    0xFF1E5FAD,
                                  ).withOpacity(0.3),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.location_on_rounded,
                                  color: Colors.white,
                                  size: sw * 0.035,
                                ),
                                SizedBox(width: sw * 0.012),
                                Text(
                                  'See Live Location',
                                  style: TextStyle(
                                    fontSize: sw * 0.027,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoChip(IconData icon, String label, double sw, double sh) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: sw * 0.03, color: const Color(0xFFADB5C8)),
        SizedBox(width: sw * 0.015),
        Text(
          label,
          style: TextStyle(
            fontSize: sw * 0.029,
            color: const Color(0xFF8E9BB5),
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  void _showLiveLocationPopup(_BusResult bus) {
    showDialog(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black54,
      builder: (ctx) => _LiveLocationPopup(bus: bus),
    );
  }

  IconData _fallbackIcon(int index) {
    switch (index) {
      case 0:
        return Icons.home_rounded;
      case 1:
        return Icons.notifications_rounded;
      case 2:
        return Icons.leaderboard_rounded;
      case 3:
        return Icons.person_rounded;
      default:
        return Icons.circle;
    }
  }
}

// Enum for active field tracking
enum _ActiveField { from, to, route }

// Custom painter for the from→to connector line
class _ConnectorPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const double dotRadius = 5.0;
    const Color lineColor = Color(0xFFCBD5E8);
    const Color originColor = Color(0xFF1E5FAD);
    const Color destinationColor = Color(0xFF2ECC71);

    final linePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    // Dashed line between dots
    final double startY = dotRadius * 2 + 4;
    final double endY = size.height - dotRadius * 2 - 4;
    double y = startY + 4;
    const double dashLength = 4;
    const double dashGap = 4;
    while (y < endY) {
      canvas.drawLine(
        Offset(size.width / 2, y),
        Offset(size.width / 2, (y + dashLength).clamp(0, endY)),
        linePaint,
      );
      y += dashLength + dashGap;
    }

    // Origin dot (filled blue)
    final originPaint = Paint()
      ..color = originColor
      ..style = PaintingStyle.fill;
    canvas.drawCircle(
      Offset(size.width / 2, dotRadius + 2),
      dotRadius,
      originPaint,
    );

    // Destination dot (filled green)
    final destPaint = Paint()
      ..color = destinationColor
      ..style = PaintingStyle.fill;
    canvas.drawCircle(
      Offset(size.width / 2, size.height - dotRadius - 2),
      dotRadius,
      destPaint,
    );

    // White rings around dots
    final ringPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawCircle(
      Offset(size.width / 2, dotRadius + 2),
      dotRadius,
      ringPaint,
    );
    canvas.drawCircle(
      Offset(size.width / 2, size.height - dotRadius - 2),
      dotRadius,
      ringPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _NavItem {
  final String label;
  final String animation;

  const _NavItem({required this.label, required this.animation});
}

// ── Bus result data model ──
class _BusResult {
  final String routeNumber;
  final String busName;
  final String from;
  final String to;
  final String startTime;
  final String endTime;
  final String startDate;
  final String endDate;
  final bool isOnJourney;
  final double currentLat;
  final double currentLng;

  const _BusResult({
    required this.routeNumber,
    required this.busName,
    required this.from,
    required this.to,
    required this.startTime,
    required this.endTime,
    required this.startDate,
    required this.endDate,
    required this.isOnJourney,
    required this.currentLat,
    required this.currentLng,
  });
}

// ── Live Location Popup ──
class _LiveLocationPopup extends StatelessWidget {
  final _BusResult bus;
  const _LiveLocationPopup({required this.bus});

  @override
  Widget build(BuildContext context) {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;

    return GestureDetector(
      onTap: () => Navigator.of(context).pop(),
      child: Material(
        color: Colors.transparent,
        child: Center(
          child: GestureDetector(
            // Prevent taps inside the card from closing
            onTap: () {},
            child: Container(
              width: sw * 0.9,
              constraints: BoxConstraints(maxHeight: sh * 0.75),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(sw * 0.06),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.18),
                    blurRadius: 32,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Header
                  Container(
                    padding: EdgeInsets.fromLTRB(
                      sw * 0.05,
                      sh * 0.022,
                      sw * 0.04,
                      sh * 0.018,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF2370D5), Color(0xFF1A3C6E)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(sw * 0.06),
                        topRight: Radius.circular(sw * 0.06),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.location_on_rounded,
                          color: Colors.white,
                          size: sw * 0.055,
                        ),
                        SizedBox(width: sw * 0.025),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Live Location',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: sw * 0.042,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                '${bus.busName}  ·  Route ${bus.routeNumber}',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: sw * 0.03,
                                ),
                              ),
                            ],
                          ),
                        ),
                        GestureDetector(
                          onTap: () => Navigator.of(context).pop(),
                          child: Container(
                            width: sw * 0.08,
                            height: sw * 0.08,
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.2),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.close_rounded,
                              color: Colors.white,
                              size: sw * 0.045,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Map area or not-started message
                  bus.isOnJourney
                      ? _buildMapView(context, sw, sh)
                      : _buildNotStartedView(sw, sh),

                  // From → To footer
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: sw * 0.05,
                      vertical: sh * 0.018,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF4F6FB),
                      borderRadius: BorderRadius.only(
                        bottomLeft: Radius.circular(sw * 0.06),
                        bottomRight: Radius.circular(sw * 0.06),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.circle,
                          size: sw * 0.022,
                          color: const Color(0xFF1E5FAD),
                        ),
                        SizedBox(width: sw * 0.015),
                        Text(
                          bus.from,
                          style: TextStyle(
                            fontSize: sw * 0.032,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF1A1A2E),
                          ),
                        ),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: sw * 0.025),
                          child: Icon(
                            Icons.arrow_forward_rounded,
                            size: sw * 0.04,
                            color: const Color(0xFFADB5C8),
                          ),
                        ),
                        Icon(
                          Icons.location_on_rounded,
                          size: sw * 0.026,
                          color: const Color(0xFF2ECC71),
                        ),
                        SizedBox(width: sw * 0.01),
                        Text(
                          bus.to,
                          style: TextStyle(
                            fontSize: sw * 0.032,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF1A1A2E),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMapView(BuildContext context, double sw, double sh) {
    return SizedBox(
      height: sh * 0.38,
      child: ClipRect(
        child: Stack(
          children: [
            // Map background using CustomPaint
            CustomPaint(
              size: Size(sw * 0.9, sh * 0.38),
              painter: _MapPainter(
                busLat: bus.currentLat,
                busLng: bus.currentLng,
                fromLat: bus.from.toLowerCase().contains('jaffna')
                    ? 9.6615
                    : 6.9271,
                fromLng: bus.from.toLowerCase().contains('jaffna')
                    ? 80.0255
                    : 79.8612,
                toLat: bus.to.toLowerCase().contains('jaffna')
                    ? 9.6615
                    : 6.9271,
                toLng: bus.to.toLowerCase().contains('jaffna')
                    ? 80.0255
                    : 79.8612,
              ),
            ),

            // Map attribution label
            Positioned(
              bottom: sh * 0.01,
              right: sw * 0.03,
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: sw * 0.02,
                  vertical: sh * 0.004,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.85),
                  borderRadius: BorderRadius.circular(sw * 0.02),
                ),
                child: Text(
                  '© OpenStreetMap',
                  style: TextStyle(
                    fontSize: sw * 0.022,
                    color: const Color(0xFF8E9BB5),
                  ),
                ),
              ),
            ),

            // Live badge
            Positioned(
              top: sh * 0.015,
              left: sw * 0.035,
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: sw * 0.03,
                  vertical: sh * 0.006,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(sw * 0.04),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: sw * 0.02,
                      height: sw * 0.02,
                      decoration: const BoxDecoration(
                        color: Color(0xFF2ECC71),
                        shape: BoxShape.circle,
                      ),
                    ),
                    SizedBox(width: sw * 0.015),
                    Text(
                      'LIVE',
                      style: TextStyle(
                        fontSize: sw * 0.028,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF27AE60),
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Coordinates info
            Positioned(
              top: sh * 0.015,
              right: sw * 0.035,
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: sw * 0.03,
                  vertical: sh * 0.006,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E5FAD),
                  borderRadius: BorderRadius.circular(sw * 0.04),
                ),
                child: Text(
                  '${bus.currentLat.toStringAsFixed(4)}, ${bus.currentLng.toStringAsFixed(4)}',
                  style: TextStyle(
                    fontSize: sw * 0.024,
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotStartedView(double sw, double sh) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: sw * 0.06, vertical: sh * 0.03),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: sw * 0.18,
            height: sw * 0.18,
            decoration: const BoxDecoration(
              color: Color(0xFFFFF3E0),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.schedule_rounded,
              color: const Color(0xFFE65100),
              size: sw * 0.1,
            ),
          ),
          SizedBox(height: sh * 0.018),
          Text(
            'Journey Not Started Yet',
            style: TextStyle(
              fontSize: sw * 0.042,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF1A1A2E),
            ),
          ),
          SizedBox(height: sh * 0.008),
          Text(
            'This bus is still at the stand.\nLive tracking will be available\nonce the journey begins.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: sw * 0.032,
              color: const Color(0xFF8E9BB5),
              height: 1.5,
            ),
          ),
          SizedBox(height: sh * 0.016),
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: sw * 0.04,
              vertical: sh * 0.007,
            ),
            decoration: BoxDecoration(
              color: const Color(0xFFEBF2FF),
              borderRadius: BorderRadius.circular(sw * 0.04),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.access_time_rounded,
                  size: sw * 0.035,
                  color: const Color(0xFF1E5FAD),
                ),
                SizedBox(width: sw * 0.015),
                Text(
                  'Departs at ${bus.startTime}  ·  ${bus.startDate}',
                  style: TextStyle(
                    fontSize: sw * 0.03,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF1E5FAD),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Simulated Map Painter ──
class _MapPainter extends CustomPainter {
  final double busLat, busLng, fromLat, fromLng, toLat, toLng;

  _MapPainter({
    required this.busLat,
    required this.busLng,
    required this.fromLat,
    required this.fromLng,
    required this.toLat,
    required this.toLng,
  });

  Offset _toCanvas(double lat, double lng, Size size) {
    const minLat = 5.9, maxLat = 9.9;
    const minLng = 79.7, maxLng = 81.9;
    final x = ((lng - minLng) / (maxLng - minLng)) * size.width;
    final y = ((maxLat - lat) / (maxLat - minLat)) * size.height;
    return Offset(x, y);
  }

  @override
  void paint(Canvas canvas, Size size) {
    // Background
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFE8EEF6),
    );

    // Grid lines (fake map tiles)
    final gridPaint = Paint()
      ..color = const Color(0xFFD0DAE8)
      ..strokeWidth = 0.5;
    for (double x = 0; x < size.width; x += size.width / 8) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += size.height / 6) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    // Road-like horizontal bands
    final roadPaint = Paint()..color = const Color(0xFFFFFFFF);
    for (
      double y = size.height * 0.15;
      y < size.height;
      y += size.height * 0.18
    ) {
      canvas.drawRect(
        Rect.fromLTWH(0, y, size.width, size.height * 0.04),
        roadPaint,
      );
    }
    for (double x = size.width * 0.1; x < size.width; x += size.width * 0.22) {
      canvas.drawRect(
        Rect.fromLTWH(x, 0, size.width * 0.04, size.height),
        roadPaint,
      );
    }

    // Route line
    final startPt = _toCanvas(fromLat, fromLng, size);
    final endPt = _toCanvas(toLat, toLng, size);
    final busPt = _toCanvas(busLat, busLng, size);

    final routePaint = Paint()
      ..color = const Color(0xFF1E5FAD).withOpacity(0.35)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawLine(startPt, endPt, routePaint);

    final activeRoutePaint = Paint()
      ..color = const Color(0xFF1E5FAD)
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawLine(startPt, busPt, activeRoutePaint);

    // Origin pin
    canvas.drawCircle(startPt, 7, Paint()..color = const Color(0xFF1E5FAD));
    canvas.drawCircle(startPt, 4, Paint()..color = Colors.white);

    // Destination pin
    canvas.drawCircle(endPt, 7, Paint()..color = const Color(0xFF2ECC71));
    canvas.drawCircle(endPt, 4, Paint()..color = Colors.white);

    // Bus pin (outer glow)
    canvas.drawCircle(
      busPt,
      18,
      Paint()..color = const Color(0xFF1E5FAD).withOpacity(0.18),
    );
    canvas.drawCircle(
      busPt,
      13,
      Paint()..color = const Color(0xFF1E5FAD).withOpacity(0.35),
    );

    // Bus pin body
    final busBodyPaint = Paint()..color = const Color(0xFF1E5FAD);
    canvas.drawCircle(busPt, 10, busBodyPaint);
    canvas.drawCircle(busPt, 6, Paint()..color = Colors.white);

    // Bus icon dot
    canvas.drawCircle(busPt, 3, Paint()..color = const Color(0xFF1E5FAD));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
