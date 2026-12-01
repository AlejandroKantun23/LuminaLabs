import React, { useCallback, useEffect, useMemo, useRef, useState } from "react";
import {
  cambiarEstadoPedido,
  cobrarPedido,
  getPedido,
  getPedidos,
  getResumenDia,
} from "../api/client";
import type { Metodo, PedidoApi, ResumenDia } from "../api/client";
import {
  PedidoDetalleModal,
  type PedidoModalData,
} from "../components/modals/detallepedido";

interface Props {
  refreshKey: number;
  onOrderChanged?: () => void;
}

const stateLabels: Record<PedidoApi["estado"], string> = {
  pendiente: "Pendiente",
  confirmado_apartado: "Confirmado",
  listo_en_tienda: "Listo en tienda",
  completado: "Completado",
  cancelado: "Cancelado",
};

const stateStyles: Record<PedidoApi["estado"], string> = {
  pendiente: "bg-amber-100 text-amber-800 border border-amber-200",
  confirmado_apartado: "bg-sky-100 text-sky-800 border border-sky-200",
  listo_en_tienda: "bg-indigo-100 text-indigo-800 border border-indigo-200",
  completado: "bg-emerald-100 text-emerald-800 border border-emerald-200",
  cancelado: "bg-rose-100 text-rose-700 border border-rose-200",
};

const dateTime = (value: string | null) => {
  if (!value) return "Sin fecha";
  const date = new Date(value);
  if (isNaN(date.getTime())) return value;
  return `${date.toLocaleDateString("es-MX")} ${date.toLocaleTimeString(
    "es-MX",
    {
      hour: "2-digit",
      minute: "2-digit",
      hour12: false,
    },
  )} h`;
};

export const Pedidos: React.FC<Props> = ({ refreshKey, onOrderChanged }) => {
  const [pedidos, setPedidos] = useState<PedidoApi[]>([]);
  const [summary, setSummary] = useState<ResumenDia | null>(null);
  const [selectedPedido, setSelectedPedido] = useState<PedidoModalData | null>(
    null,
  );
  const [isModalOpen, setIsModalOpen] = useState(false);
  const [search, setSearch] = useState("");
  const [statusFilter, setStatusFilter] = useState<string>("activos");
  const [currentPage, setCurrentPage] = useState(1);
  const [loading, setLoading] = useState(true);
  const [isRefreshing, setIsRefreshing] = useState(false);
  const [lastUpdated, setLastUpdated] = useState<string>("");
  const [error, setError] = useState("");
  const itemsPerPage = 8;

  const isMountedRef = useRef(true);
  const requestSeqRef = useRef(0);

  const fetchPedidos = useCallback(async (silent = false) => {
    const seq = ++requestSeqRef.current;

    if (silent) {
      setIsRefreshing(true);
    } else {
      setLoading(true);
    }

    try {
      // Promise.allSettled garantiza que los pedidos carguen aunque falle resumen-dia
      const [ordersResult, summaryResult] = await Promise.allSettled([
        getPedidos(),
        getResumenDia(),
      ]);

      if (!isMountedRef.current || seq !== requestSeqRef.current) return;

      if (ordersResult.status === "fulfilled") {
        setPedidos(Array.isArray(ordersResult.value) ? ordersResult.value : []);
        setError("");
        setLastUpdated(
          new Date().toLocaleTimeString("es-MX", {
            hour: "2-digit",
            minute: "2-digit",
            second: "2-digit",
            hour12: false,
          }),
        );
      } else {
        setError(
          ordersResult.reason instanceof Error
            ? ordersResult.reason.message
            : "No se pudieron cargar los pedidos.",
        );
      }

      if (summaryResult.status === "fulfilled") {
        setSummary(summaryResult.value);
      }
    } finally {
      if (isMountedRef.current && seq === requestSeqRef.current) {
        setLoading(false);
        setIsRefreshing(false);
      }
    }
  }, []);

  // Carga inicial + recarga automática cada 8 segundos y al enfocar la ventana
  useEffect(() => {
    isMountedRef.current = true;
    void fetchPedidos(false);

    const intervalId = window.setInterval(() => {
      void fetchPedidos(true);
    }, 8000);

    const handleFocus = () => {
      void fetchPedidos(true);
    };

    window.addEventListener("focus", handleFocus);
    return () => {
      isMountedRef.current = false;
      window.clearInterval(intervalId);
      window.removeEventListener("focus", handleFocus);
    };
  }, [refreshKey, fetchPedidos]);

  // Contadores por estado para las pestañas rápidas
  const counts = useMemo(() => {
    const c = {
      activos: 0,
      pendiente: 0,
      confirmado_apartado: 0,
      listo_en_tienda: 0,
      completado: 0,
      cancelado: 0,
      todos: pedidos.length,
    };
    for (const p of pedidos) {
      if (p.estado in c) {
        c[p.estado] += 1;
      }
      if (
        p.estado === "pendiente" ||
        p.estado === "confirmado_apartado" ||
        p.estado === "listo_en_tienda"
      ) {
        c.activos += 1;
      }
    }
    return c;
  }, [pedidos]);

  const filteredPedidos = useMemo(() => {
    const term = search.trim().toLowerCase();
    return pedidos.filter((pedido) => {
      const matchesSearch =
        !term ||
        [
          pedido.folio,
          pedido.cliente,
          pedido.contacto ?? "",
          pedido.articulos_resumen ?? "",
        ].some((value) => value.toLowerCase().includes(term));

      const matchesStatus =
        statusFilter === "todos"
          ? true
          : statusFilter === "activos"
            ? ["pendiente", "confirmado_apartado", "listo_en_tienda"].includes(
                pedido.estado,
              )
            : pedido.estado === statusFilter;

      return matchesSearch && matchesStatus;
    });
  }, [pedidos, search, statusFilter]);

  const totalPages = Math.max(
    1,
    Math.ceil(filteredPedidos.length / itemsPerPage),
  );
  const safePage = Math.min(currentPage, totalPages);
  const paginatedPedidos = filteredPedidos.slice(
    (safePage - 1) * itemsPerPage,
    safePage * itemsPerPage,
  );

  const handleOpenDetalle = async (pedido: PedidoApi) => {
    try {
      const detail = await getPedido(pedido.id);
      setSelectedPedido({
        id: detail.folio,
        backendId: detail.id,
        cliente: detail.cliente,
        contacto: detail.contacto,
        fechaPedido: dateTime(detail.fecha_creacion),
        fechaEntrega: dateTime(detail.fecha_limite_recogida),
        estado: stateLabels[detail.estado],
        estadoApi: detail.estado,
        articulosResumen: detail.articulos_resumen ?? "Sin artículos",
        articulosCount: Number(detail.articulos_count ?? 0),
        total: Number(detail.total ?? 0),
        detalle: detail.detalle ?? [],
      });
      setIsModalOpen(true);
    } catch (requestError) {
      setError(
        requestError instanceof Error
          ? requestError.message
          : "No se pudo cargar el detalle del pedido.",
      );
    }
  };

  const cancelOrder = async () => {
    if (!selectedPedido) return false;
    await cambiarEstadoPedido(selectedPedido.backendId, "cancelado");
    await fetchPedidos(true);
    onOrderChanged?.();
    return true;
  };

  const advanceOrder = async (metodo: Metodo) => {
    if (!selectedPedido) return false;
    if (selectedPedido.estadoApi === "listo_en_tienda") {
      await cobrarPedido(selectedPedido.backendId, metodo);
    } else {
      const nextState: Partial<
        Record<PedidoApi["estado"], PedidoApi["estado"]>
      > = {
        pendiente: "confirmado_apartado",
        confirmado_apartado: "listo_en_tienda",
      };
      const next = nextState[selectedPedido.estadoApi];
      if (!next) return false;
      await cambiarEstadoPedido(selectedPedido.backendId, next);
    }
    await fetchPedidos(true);
    onOrderChanged?.();
    return true;
  };

  const filterTabs = [
    { id: "activos", label: "Activos", count: counts.activos },
    { id: "pendiente", label: "Pendientes", count: counts.pendiente },
    {
      id: "confirmado_apartado",
      label: "Confirmados",
      count: counts.confirmado_apartado,
    },
    { id: "listo_en_tienda", label: "Listos", count: counts.listo_en_tienda },
    { id: "completado", label: "Completados", count: counts.completado },
    { id: "cancelado", label: "Cancelados", count: counts.cancelado },
    { id: "todos", label: "Todos", count: counts.todos },
  ];

  return (
    <div className="space-y-5">
      {/* Encabezado con botón manual de actualización */}
      <div className="flex flex-col sm:flex-row justify-between items-start sm:items-center gap-3">
        <div>
          <h1 className="text-xl font-extrabold text-slate-900">
            Pedidos desde App Móvil (F2)
          </h1>
          <p className="text-xs text-sky-700 font-semibold mt-0.5">
            Sincronización automática con la app móvil
            {lastUpdated ? ` · Última actualización: ${lastUpdated}` : ""}
          </p>
        </div>

        <button
          type="button"
          onClick={() => void fetchPedidos(true)}
          disabled={isRefreshing}
          className="px-4 py-2 bg-white hover:bg-sky-50 border border-sky-200 text-sky-800 rounded-xl text-xs font-bold shadow-2xs transition cursor-pointer disabled:opacity-60"
        >
          {isRefreshing ? "Actualizando..." : "↻ Actualizar pedidos"}
        </button>
      </div>

      {/* Tarjetas KPI */}
      <div className="grid grid-cols-1 sm:grid-cols-3 gap-3">
        <div className="bg-white border border-slate-200 p-4 rounded-xl shadow-xs">
          <span className="text-[11px] text-slate-500 font-bold block mb-1">
            Pedidos Activos
          </span>
          <span className="text-2xl font-extrabold text-amber-600">
            {counts.activos}
          </span>
          <span className="text-[10px] text-slate-500 block mt-0.5">
            {counts.pendiente} nuevos sin confirmar ·{" "}
            {counts.confirmado_apartado} confirmados
          </span>
        </div>

        <div className="bg-white border border-slate-200 p-4 rounded-xl shadow-xs">
          <span className="text-[11px] text-slate-500 font-bold block mb-1">
            Listos para cobrar
          </span>
          <span className="text-2xl font-extrabold text-sky-700">
            {counts.listo_en_tienda}
          </span>
          <span className="text-[10px] text-slate-500 block mt-0.5">
            Stock ya apartado; listos para entrega al cliente
          </span>
        </div>

        <div className="bg-white border border-slate-200 p-4 rounded-xl shadow-xs">
          <span className="text-[11px] text-slate-500 font-bold block mb-1">
            Completados hoy
          </span>
          <span className="text-2xl font-extrabold text-emerald-700">
            {summary?.pedidos_completados_hoy ?? counts.completado}
          </span>
          <span className="text-[10px] text-slate-500 block mt-0.5">
            Apartados cobrados y entregados hoy
          </span>
        </div>
      </div>

      {error && (
        <p role="alert" className="text-xs font-semibold text-rose-600">
          {error}
        </p>
      )}

      {/* Buscador, Pestañas de Estado y Tabla */}
      <div className="bg-white border border-slate-200 rounded-xl shadow-xs p-4 sm:p-5 space-y-4">
        {/* Pestañas rápidas con contadores */}
        <div className="flex flex-wrap gap-1.5">
          {filterTabs.map((tab) => {
            const active = statusFilter === tab.id;
            return (
              <button
                key={tab.id}
                type="button"
                onClick={() => {
                  setStatusFilter(tab.id);
                  setCurrentPage(1);
                }}
                className={`px-3 py-1.5 rounded-lg text-xs font-bold border transition cursor-pointer flex items-center gap-1.5 ${
                  active
                    ? "bg-sky-600 text-white border-sky-600 shadow-2xs"
                    : "bg-slate-50 text-slate-700 border-slate-200 hover:bg-sky-50 hover:text-sky-700"
                }`}
              >
                <span>{tab.label}</span>
                <span
                  className={`px-1.5 py-0.5 rounded-full text-[10px] font-extrabold leading-none ${
                    active
                      ? "bg-sky-800/60 text-white"
                      : "bg-slate-200 text-slate-700"
                  }`}
                >
                  {tab.count}
                </span>
              </button>
            );
          })}
        </div>

        <div>
          <label
            htmlFor="buscar-pedido"
            className="block text-[11px] font-bold text-slate-700 mb-1"
          >
            Buscar pedido
          </label>
          <input
            id="buscar-pedido"
            type="text"
            value={search}
            onChange={(event) => {
              setSearch(event.target.value);
              setCurrentPage(1);
            }}
            placeholder="Buscar por folio (ej. P-00001), cliente, teléfono o producto..."
            className="w-full max-w-lg bg-slate-50 border border-slate-200 rounded-lg px-3 py-2 text-xs text-slate-800 placeholder-slate-400 focus:outline-none focus:border-sky-500 focus:bg-white"
          />
        </div>

        {/* Vista móvil */}
        <ul className="md:hidden space-y-3">
          {paginatedPedidos.map((pedido) => (
            <li
              key={pedido.id}
              className="border border-slate-200 rounded-xl p-4 bg-slate-50/50 space-y-2"
            >
              <div className="flex items-center justify-between gap-2">
                <span className="font-mono font-extrabold text-sky-700 text-sm">
                  {pedido.folio}
                </span>
                <span
                  className={`px-2 py-0.5 rounded-full text-[10px] font-bold ${stateStyles[pedido.estado]}`}
                >
                  {stateLabels[pedido.estado]}
                </span>
              </div>
              <div className="text-xs font-bold text-slate-900">
                {pedido.cliente}{" "}
                <span className="font-normal text-slate-500">
                  · ${Number(pedido.total || 0).toFixed(2)}
                </span>
              </div>
              <div className="text-xs text-slate-700">
                {pedido.articulos_resumen ?? "Sin artículos"} (
                {Number(pedido.articulos_count ?? 0)} art.)
              </div>
              <button
                type="button"
                onClick={() => void handleOpenDetalle(pedido)}
                className="w-full mt-2 bg-sky-600 hover:bg-sky-700 text-white rounded-lg py-2 text-xs font-bold cursor-pointer"
              >
                Ver detalle / Gestionar
              </button>
            </li>
          ))}
        </ul>

        {/* Vista escritorio */}
        <div className="hidden md:block overflow-x-auto">
          <table className="w-full min-w-[760px] text-left text-xs border-collapse">
            <thead>
              <tr className="border-b border-slate-200 text-sky-800 font-bold text-[11px] uppercase">
                <th scope="col" className="pb-3 pr-3">
                  Folio
                </th>
                <th scope="col" className="pb-3 pr-3">
                  Cliente
                </th>
                <th scope="col" className="pb-3 pr-3">
                  Artículos
                </th>
                <th scope="col" className="pb-3 pr-3">
                  Solicitado / Límite
                </th>
                <th scope="col" className="pb-3 pr-3 text-center">
                  Estado
                </th>
                <th scope="col" className="pb-3 pr-3 text-right">
                  Total (MXN)
                </th>
                <th scope="col" className="pb-3 text-right">
                  Acción
                </th>
              </tr>
            </thead>
            <tbody className="divide-y divide-slate-100">
              {loading ? (
                <tr>
                  <td colSpan={7} className="py-10 text-center text-slate-400">
                    Cargando pedidos...
                  </td>
                </tr>
              ) : paginatedPedidos.length === 0 ? (
                <tr>
                  <td colSpan={7} className="py-10 text-center text-slate-400">
                    {counts.todos === 0
                      ? "Aún no hay pedidos realizados desde la app móvil."
                      : "No hay pedidos en este filtro. Prueba cambiar a la pestaña Todos."}
                  </td>
                </tr>
              ) : (
                paginatedPedidos.map((pedido) => {
                  const created = dateTime(pedido.fecha_creacion);
                  const pickup = pedido.fecha_limite_recogida
                    ? dateTime(pedido.fecha_limite_recogida)
                    : "Sin fecha";
                  return (
                    <tr
                      key={pedido.id}
                      className="text-slate-800 hover:bg-sky-50/50 transition"
                    >
                      <td className="py-3.5 pr-3 font-mono font-extrabold text-sky-700">
                        {pedido.folio}
                      </td>
                      <td className="py-3.5 pr-3">
                        <div className="font-bold text-slate-900">
                          {pedido.cliente}
                        </div>
                        <div className="text-[10px] text-slate-500">
                          {pedido.contacto ?? "Sin teléfono"}
                        </div>
                      </td>
                      <td className="py-3.5 pr-3">
                        <div className="font-semibold text-slate-900">
                          {pedido.articulos_resumen ?? "Sin artículos"}
                        </div>
                        <div className="text-[10px] text-slate-500">
                          {Number(pedido.articulos_count ?? 0)}{" "}
                          {Number(pedido.articulos_count ?? 0) === 1
                            ? "artículo"
                            : "artículos"}
                        </div>
                      </td>
                      <td className="py-3.5 pr-3 text-[11px]">
                        <div className="text-slate-700 font-medium">
                          {created}
                        </div>
                        <div className="text-[10px] text-slate-400">
                          Límite: {pickup}
                        </div>
                      </td>
                      <td className="py-3.5 pr-3 text-center">
                        <span
                          className={`inline-block px-2.5 py-0.5 rounded-full text-[10px] font-bold ${stateStyles[pedido.estado]}`}
                        >
                          {stateLabels[pedido.estado]}
                        </span>
                      </td>
                      <td className="py-3.5 pr-3 text-right font-extrabold text-slate-900">
                        ${Number(pedido.total || 0).toFixed(2)}
                      </td>
                      <td className="py-3.5 text-right">
                        <button
                          type="button"
                          onClick={() => void handleOpenDetalle(pedido)}
                          className="text-xs text-sky-700 hover:underline font-bold cursor-pointer"
                        >
                          {pedido.estado === "listo_en_tienda"
                            ? "Cobrar y entregar"
                            : "Ver detalle"}
                        </button>
                      </td>
                    </tr>
                  );
                })
              )}
            </tbody>
          </table>
        </div>

        {/* Pie y paginación */}
        <div className="pt-3 border-t border-slate-100 flex flex-col sm:flex-row sm:justify-between sm:items-center gap-3 text-[11px] text-slate-500">
          <span>
            *Un pedido se cancela automáticamente al pasar 3 días sin recogerlo
            (devuelve el stock).
          </span>
          <div className="flex items-center gap-2 self-end sm:self-auto">
            <span>
              Página {safePage} de {totalPages}
            </span>
            <button
              type="button"
              disabled={safePage <= 1}
              onClick={() => setCurrentPage((p) => Math.max(1, p - 1))}
              className="border border-sky-200 rounded-lg px-2.5 py-1 text-sky-700 hover:bg-sky-50 disabled:opacity-40 cursor-pointer"
            >
              &lt;
            </button>
            <button
              type="button"
              disabled={safePage >= totalPages}
              onClick={() => setCurrentPage((p) => Math.min(totalPages, p + 1))}
              className="border border-sky-200 rounded-lg px-2.5 py-1 text-sky-700 hover:bg-sky-50 disabled:opacity-40 cursor-pointer"
            >
              &gt;
            </button>
          </div>
        </div>
      </div>

      <PedidoDetalleModal
        isOpen={isModalOpen}
        onClose={() => setIsModalOpen(false)}
        pedido={selectedPedido}
        onCancel={cancelOrder}
        onAdvance={advanceOrder}
      />
    </div>
  );
};