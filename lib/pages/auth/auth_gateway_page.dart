import 'package:flutter/material.dart';
import 'package:multiplayer_demo/pages/auth/login_page.dart';
import 'package:multiplayer_demo/pages/auth/register_page.dart';

class AuthGatewayPage extends StatefulWidget {
  const AuthGatewayPage({super.key});

  @override
  State<AuthGatewayPage> createState() => _AuthGatewayPageState();
}

class _AuthGatewayPageState extends State<AuthGatewayPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Demo Backend Multiplayer'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Login'),
            Tab(text: 'Register'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [
          LoginPage(),
          RegisterPage(),
        ],
      ),
    );
  }
}
  