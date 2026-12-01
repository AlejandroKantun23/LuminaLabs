import 'package:flutter/material.dart';

import '../models/usuario.dart';
import '../services/session_service.dart';
import '../services/usuario_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  static const Color _primaryBlue = Color(0xFF0077C8);
  static const Color _bgLight = Color(0xFFF6F8FA);
  static const Color _textDark = Color(0xFF1E293B);

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final TextEditingController _telefonoController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  Usuario? _usuario;
  bool _cargando = true;
  bool _huboError = false;
  bool _editando = false;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    _cargarUsuario();
  }

  @override
  void dispose() {
    _telefonoController.dispose();
    super.dispose();
  }

  Future<void> _cargarUsuario() async {
    setState(() {
      _cargando = true;
      _huboError = false;
      _editando = false;
    });

    try {
      final usuarioServidor = await UsuarioService.verificarSesion();
      final usuario = usuarioServidor ?? await SessionService.obtenerUsuario();

      if (!mounted) return;
      setState(() {
        _usuario = usuario;
        _telefonoController.text = usuario?.telefono ?? '';
        _cargando = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _huboError = true;
        _cargando = false;
      });
    }
  }

  void _activarEdicion() {
    setState(() {
      _telefonoController.text = _usuario?.telefono ?? '';
      _editando = true;
    });
  }

  void _cancelarEdicion() {
    setState(() {
      _telefonoController.text = _usuario?.telefono ?? '';
      _editando = false;
    });
  }

  Future<void> _guardarTelefono() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _guardando = true);

    try {
      final usuarioActualizado = await UsuarioService.actualizarTelefono(
        _telefonoController.text,
      );

      if (!mounted) return;
      setState(() {
        _usuario = usuarioActualizado;
        _telefonoController.text = usuarioActualizado.telefono ?? '';
        _editando = false;
        _guardando = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Teléfono actualizado correctamente.'),
          backgroundColor: Colors.green,
        ),
      );
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() => _guardando = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.mensaje),
          backgroundColor: Colors.redAccent,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _guardando = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ocurrió un error inesperado al guardar.'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ProfileScreen._bgLight,
      appBar: AppBar(
        title: const Text(
          'Perfil',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: ProfileScreen._textDark,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        actions: [
          IconButton(
            onPressed: _guardando ? null : _cargarUsuario,
            tooltip: 'Actualizar perfil',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_cargando) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_huboError) {
      return _mensajeEstado(
        icon: Icons.error_outline,
        mensaje: 'No se pudieron cargar los datos de la cuenta.',
      );
    }

    if (_usuario == null) {
      return _mensajeEstado(
        icon: Icons.person_outline,
        mensaje: 'No hay una sesión activa.',
      );
    }

    return _contenidoPerfil(_usuario!);
  }

  Widget _mensajeEstado({required IconData icon, required String mensaje}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: ProfileScreen._primaryBlue),
            const SizedBox(height: 12),
            Text(
              mensaje,
              textAlign: TextAlign.center,
              style: const TextStyle(color: ProfileScreen._textDark),
            ),
          ],
        ),
      ),
    );
  }

  Widget _contenidoPerfil(Usuario usuario) {
    final rol = switch (usuario.rol) {
      'cliente' => 'Cliente',
      'empleado' => 'Empleado',
      'admin' => 'Administrador',
      _ => usuario.rol,
    };

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE6ECF2)),
            ),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 28,
                  backgroundColor: Color(0xFFE0F2FE),
                  child: Icon(
                    Icons.person_rounded,
                    size: 32,
                    color: ProfileScreen._primaryBlue,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        usuario.nombre,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: ProfileScreen._textDark,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        usuario.email,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Colors.grey,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        rol,
                        style: const TextStyle(
                          fontSize: 12,
                          color: ProfileScreen._primaryBlue,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE6ECF2)),
            ),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Datos de contacto',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: ProfileScreen._textDark,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _telefonoController,
                    enabled: _editando && !_guardando,
                    keyboardType: TextInputType.phone,
                    maxLength: 20,
                    validator: (value) {
                      final texto = value?.trim() ?? '';
                      if (texto.isEmpty) return null; // Permite dejarlo vacío (NULL)
                      final regex = RegExp(r'^[0-9+\s-]{7,20}$');
                      if (!regex.hasMatch(texto)) {
                        return 'Ingresa un teléfono válido (7 a 20 dígitos).';
                      }
                      return null;
                    },
                    decoration: InputDecoration(
                      labelText: 'Teléfono móvil',
                      hintText: _editando ? 'Ej. 998 123 4567' : 'No registrado',
                      counterText: _editando ? null : '',
                      prefixIcon: const Icon(Icons.phone_outlined),
                      filled: true,
                      fillColor: _editando ? Colors.white : ProfileScreen._bgLight,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: _editando
                            ? const BorderSide(color: Color(0xFFCBD5E1))
                            : BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                          color: ProfileScreen._primaryBlue,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (!_editando)
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _activarEdicion,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: ProfileScreen._primaryBlue,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text('Editar teléfono'),
                      ),
                    )
                  else
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _guardando ? null : _cancelarEdicion,
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text('Cancelar'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: _guardando ? null : _guardarTelefono,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: ProfileScreen._primaryBlue,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: _guardando
                                ? const SizedBox(
                                    height: 18,
                                    width: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text('Guardar'),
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
    );
  }
}