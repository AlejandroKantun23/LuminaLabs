import { Router } from 'express';
import { authController } from '../controllers/AuthController';
import { autenticar } from '../middleware/auth';

// RUTAS DE AUTENTICACIÓN. Prefijo montado en index.ts: /api/auth
const router = Router();

// POST /api/auth/register -> registro de cliente (teléfono opcional)
router.post('/register', authController.register);

// POST /api/auth/login -> valida correo y contraseña, responde con el token
router.post('/login', authController.login);

// POST /api/auth/verificar-correo -> comprueba si el correo existe para recuperación
router.post('/verificar-correo', authController.verificarCorreo);

// PATCH /api/auth/cambiar-password -> actualiza la contraseña del usuario
router.patch('/cambiar-password', authController.cambiarPassword);

// GET /api/auth/me -> datos del usuario con sesión iniciada
router.get('/me', autenticar, authController.me);

// PATCH /api/auth/me -> actualiza el teléfono del usuario con sesión iniciada
router.patch('/me', autenticar, authController.actualizarPerfil);

export default router;