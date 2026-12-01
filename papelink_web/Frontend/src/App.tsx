import React, { useEffect, useRef, useState } from "react";
import { crearVenta, getPedidos, setToken } from "./api/client";
import type { Metodo, Usuario } from "./api/client";
import { Splash } from "./pages/splash";
import { Login } from "./pages/login";
import { InicioPOS } from "./pages/InicioPOS";
import type { CartItem } from "./pages/InicioPOS";
import { Inventario } from "./pages/inventario";
import { Ventas } from "./pages/ventas";
import { Pedidos } from "./pages/pedidos";
import { CorteCaja } from "./pages/Corte";
import { Navbar } from "./components/navbar";
import { Sidebar } from "./components/sidebar";
import { EstadoNegocioModal } from "./components/modals/agregarventa";

const ACTIVE_ORDER_STATES = [
  "pendiente",
  "confirmado_apartado",
  "listo_en_tienda",
];

export const App: React.FC = () => {
  const [screen, setScreen] = useState<"splash" | "login" | "dashboard">(
    "splash",
  );
  const [currentUser, setCurrentUser] = useState<Usuario | null>(null);
  const [currentView, setCurrentView] = useState<string>("inicio");
  const [isMenuOpen, setIsMenuOpen] = useState(false);
  const [isCobroOpen, setIsCobroOpen] = useState(false);
  const [cart, setCart] = useState<CartItem[]>([]);
  const [saleError, setSaleError] = useState("");
  const [isSaleSubmitting, setIsSaleSubmitting] = useState(false);
  const [refreshKey, setRefreshKey] = useState(0);
  const [pendingOrdersCount, setPendingOrdersCount] = useState(0);
  const [newOrderToast, setNewOrderToast] = useState<string | null>(null);
  const prevPendingRef = useRef<number | null>(null);

  const totalAmount = cart.reduce(
    (acc, item) => acc + item.price * item.qty,
    0,
  );
  const totalItems = cart.reduce((acc, item) => acc + item.qty, 0);

  // Monitorea directamente /api/pedidos cada 8 s y al enfocar la ventana
  useEffect(() => {
    if (screen !== "dashboard") {
      prevPendingRef.current = null;
      return;
    }

    let active = true;
    let inFlight = false;

    const checkOrders = () => {
      if (inFlight) return;
      inFlight = true;

      getPedidos()
        .then((orders) => {
          if (!active) return;
          const list = Array.isArray(orders) ? orders : [];
          const activos = list.filter((p) =>
            ACTIVE_ORDER_STATES.includes(p.estado),
          ).length;

          if (
            prevPendingRef.current !== null &&
            activos > prevPendingRef.current
          ) {
            const diff = activos - prevPendingRef.current;
            setNewOrderToast(
              diff === 1
                ? "Nuevo pedido recibido desde la app móvil"
                : `${diff} nuevos pedidos recibidos desde la app móvil`,
            );
          }

          prevPendingRef.current = activos;
          setPendingOrdersCount(activos);
        })
        .catch(() => {
          // Silencioso para no interrumpir la operación en caja
        })
        .finally(() => {
          inFlight = false;
        });
    };

    checkOrders();
    const intervalId = window.setInterval(checkOrders, 8000);
    window.addEventListener("focus", checkOrders);

    return () => {
      active = false;
      inFlight = false;
      window.clearInterval(intervalId);
      window.removeEventListener("focus", checkOrders);
    };
  }, [screen, refreshKey, currentView]);

  // Ocultar el aviso flotante después de 6 segundos
  useEffect(() => {
    if (!newOrderToast) return;
    const t = window.setTimeout(() => setNewOrderToast(null), 6000);
    return () => window.clearTimeout(t);
  }, [newOrderToast]);

  const handleConfirmSale = async (metodo: Metodo) => {
    if (!cart.length || isSaleSubmitting) return false;
    setSaleError("");
    setIsSaleSubmitting(true);
    try {
      await crearVenta(
        cart.map((item) => ({
          producto_id: item.productId,
          cantidad: item.qty,
        })),
        metodo,
      );
      setCart([]);
      setRefreshKey((key) => key + 1);
      return true;
    } catch (requestError) {
      setSaleError(
        requestError instanceof Error
          ? requestError.message
          : "No se pudo registrar la venta.",
      );
      return false;
    } finally {
      setIsSaleSubmitting(false);
    }
  };

  const handleLogout = () => {
    setToken(null);
    setCurrentUser(null);
    setCart([]);
    setIsCobroOpen(false);
    setNewOrderToast(null);
    prevPendingRef.current = null;
    setScreen("login");
  };

  if (screen === "splash") {
    return <Splash onFinish={() => setScreen("login")} />;
  }

  if (screen === "login") {
    return (
      <Login
        onLogin={(user) => {
          setCurrentUser(user);
          setScreen("dashboard");
          setCurrentView("inicio");
          setRefreshKey((key) => key + 1);
        }}
      />
    );
  }

  return (
    <div className="min-h-screen bg-[#EAF2F8] flex flex-col font-sans select-none">
      {/* Barra superior azul estilo Eleventa */}
      <Navbar
        setScreen={handleLogout}
        onToggleMenu={() => setIsMenuOpen((prev) => !prev)}
        isMenuOpen={isMenuOpen}
        userName={
          currentUser
            ? `${currentUser.nombre} (${currentUser.rol})`
            : "Caja Principal"
        }
      />

      {/* Cinta horizontal de navegación F1 - F5 */}
      <Sidebar
        currentView={currentView}
        setCurrentView={(view) => {
          setCurrentView(view);
          if (view === "pedidos") setNewOrderToast(null);
        }}
        isOpen={isMenuOpen}
        onClose={() => setIsMenuOpen(false)}
        pendingOrdersCount={pendingOrdersCount}
      />

      {/* Notificación flotante cuando entra un pedido desde la app móvil */}
      {newOrderToast && (
        <div
          role="status"
          className="fixed bottom-5 right-5 z-50 bg-sky-700 text-white px-4 py-3 rounded-xl shadow-xl border border-sky-500 flex items-center gap-3 text-xs"
        >
          <span className="w-2.5 h-2.5 rounded-full bg-amber-400 animate-pulse shrink-0" />
          <span className="font-bold">{newOrderToast}</span>
          {currentView !== "pedidos" && (
            <button
              type="button"
              onClick={() => {
                setCurrentView("pedidos");
                setNewOrderToast(null);
              }}
              className="bg-white text-sky-800 hover:bg-sky-50 font-extrabold px-2.5 py-1 rounded-lg cursor-pointer transition"
            >
              Ver (F2)
            </button>
          )}
          <button
            type="button"
            onClick={() => setNewOrderToast(null)}
            aria-label="Cerrar notificación"
            className="text-sky-200 hover:text-white font-bold cursor-pointer"
          >
            ✕
          </button>
        </div>
      )}

      {/* Área de trabajo principal */}
      <main className="flex-1 overflow-y-auto w-full max-w-[1440px] mx-auto p-4 sm:p-6">
        {currentView === "inicio" && (
          <InicioPOS
            cart={cart}
            setCart={setCart}
            onOpenCobro={() => {
              setSaleError("");
              setIsCobroOpen(true);
            }}
            refreshKey={refreshKey}
          />
        )}

        {currentView === "pedidos" && (
          <Pedidos
            refreshKey={refreshKey}
            onOrderChanged={() => setRefreshKey((key) => key + 1)}
          />
        )}

        {currentView === "inventario" && (
          <Inventario
            refreshKey={refreshKey}
            onInventoryChanged={() => setRefreshKey((key) => key + 1)}
          />
        )}

        {currentView === "corte" && <CorteCaja refreshKey={refreshKey} />}

        {currentView === "ventas" && <Ventas refreshKey={refreshKey} />}
      </main>

      {/* Modal de cobro F12 */}
      <EstadoNegocioModal
        isOpen={isCobroOpen}
        onClose={() => setIsCobroOpen(false)}
        totalAmount={totalAmount}
        totalItems={totalItems}
        onConfirmSale={handleConfirmSale}
        error={saleError}
        isSubmitting={isSaleSubmitting}
      />
    </div>
  );
};

export default App;