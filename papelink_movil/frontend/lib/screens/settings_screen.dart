import 'package:flutter/material.dart';
import '../services/session_service.dart';
import '../widgets/aviso_proximamente.dart';
import 'contactos_screen.dart';
import 'login_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static const Color _bgLight = Color(0xFFF6F8FA);
  static const Color _textDark = Color(0xFF1E293B);

  Future<void> _cerrarSesion(BuildContext context) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cerrar sesión'),
        content: const Text('¿Seguro que deseas cerrar la sesión actual?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Cerrar sesión'),
          ),
        ],
      ),
    );

    if (confirmar == true && context.mounted) {
      await SessionService.cerrarSesion();

      if (!context.mounted) return;

      Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgLight,
      appBar: AppBar(
        title: const Text(
          'Configuración',
          style: TextStyle(fontWeight: FontWeight.bold, color: _textDark),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE6ECF2)),
            ),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.notifications_outlined),
                  title: const Text('Notificaciones de pedidos'),
                  subtitle: const Text('Avisos cuando tu pedido esté listo'),
                  trailing: const Switch(
                    value: false,
                    onChanged: null,
                  ),
                  onTap: () => AvisoProximamente.mostrar(
                    context,
                    titulo: 'Próximamente',
                    mensaje:
                        'Las notificaciones en segundo plano se implementarán en una futura actualización; actualmente evaluamos las mejores herramientas para integrarlas. Por ahora puedes consultar el avance en tiempo real desde la pestaña Pedidos.',
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.support_agent_outlined),
                  title: const Text('Contacto con la papelería'),
                  subtitle: const Text('Soporte y dudas sobre reservas'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ContactosScreen(),
                      ),
                    );
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.logout_rounded),
                  title: const Text('Cerrar sesión / Cambiar modo'),
                  subtitle: const Text('Salir de la cuenta actual'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _cerrarSesion(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}