import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:vendas_app/src/application/theme/theme_viewmodel.dart';

class CustomDrawer extends StatelessWidget {
  const CustomDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: BoxDecoration(color: Colors.blue),
            child: Text(
              'Vendas App',
              style: TextStyle(color: Colors.white, fontSize: 24),
            ),
          ),
          ListTile(
            title: Text('Home'),
            onTap: () {
              Navigator.pop(context);
            },
          ),
          ListTile(
            title: Text('Clientes'),
            onTap: () {
              Navigator.pushNamed(context, '/clients');
            },
          ),
          ListTile(
            title: Text('Produtos'),
            onTap: () {
              Navigator.pushNamed(context, '/products');
            },
          ),
          ListTile(
            title: Text('Categorias'),
            onTap: () {
              Navigator.pushNamed(context, '/categories');
            },
          ),
          ListTile(
            title: Text('Pedidos'),
            onTap: () {
              Navigator.pushNamed(context, '/orders');
            },
          ),
          const Divider(),
          Consumer<ThemeViewModel>(
            builder: (context, themeViewModel, _) {
              final isDark = themeViewModel.isDarkMode;
              return SwitchListTile(
                key: const Key('theme_switch'),
                secondary: Icon(isDark ? Icons.dark_mode : Icons.light_mode),
                title: const Text('Modo escuro'),
                subtitle: Text(isDark ? 'Tema escuro ativo' : 'Tema claro ativo'),
                value: isDark,
                onChanged: themeViewModel.setDarkMode,
              );
            },
          ),
        ],
      ),
    );
  }
}
