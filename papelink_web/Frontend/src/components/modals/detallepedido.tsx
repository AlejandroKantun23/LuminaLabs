import React, { useEffect, useState } from "react";
import type { Metodo } from "../../api/client";

export interface PedidoDetalleItem {
  producto_id: number;
  nombre: string;
  imagen_url: string | null;
  cantidad: number;
  precio_unitario: number;
  subtotal: number;
}

export interface PedidoModalData {
  id: string;
  backendId: number;
  cliente: string;
  contacto: string | null;
  fechaPedido: string;
  fechaEntrega: string;
  estado: string;
  estadoApi:
    | "pendiente"
    | "confirmado_apartado"
    | "listo_en_tienda"
    | "completado"
    | "cancelado";
  articulosResumen: string;
  articulosCount: number;
  total: number;
  detalle?: PedidoDetalleItem[];
}

interface Props {
  isOpen: boolean;
  onClose: () => void;
  pedido: PedidoModalData | null;
  onCancel: () => Promise<boolean>;
  onAdvance: (metodo: Metodo) => Promise<boolean>;
}

const STEPS = [
  { key: "pendiente", label: "Recibido" },
  { key: "confirmado_apartado", label: "Confirmado" },
  { key: "listo_en_tienda", label: "Listo en tienda" },
  { key: "completado", label: "Entregado" },
] as const;

const METODOS: Array<{ id: Metodo; label: string }> = [
  { id: "efectivo", label: "Efectivo" },
  { id: "tarjeta", label: "Tarjeta" },
  { id: "transferencia", label: "Transferencia" },
];

export const PedidoDetalleModal: React.FC<Props> = ({
  isOpen,
  onClose,
  pedido,
  onCancel,
  onAdvance,
}) => {
  const [metodo, setMetodo] = useState<Metodo>("efectivo");
  const [isSubmitting, setIsSubmitting] = useState(false);
  const [error, setError] = useState("");

  useEffect(() => {
    if (!isOpen) return;
    setMetodo("efectivo");
    setError("");
    const handleKey = (e: KeyboardEvent) => {
      if (e.key === "Escape") onClose();
    };
    window.addEventListener("keydown", handleKey);
    return () => window.removeEventListener("keydown", handleKey);
  }, [isOpen, pedido?.backendId, onClose]);

  if (!isOpen || !pedido) return null;

  const isActive = !["completado", "cancelado"].includes(pedido.estadoApi);
  const isReadyToCharge = pedido.estadoApi === "listo_en_tienda";
  const currentStepIndex = STEPS.findIndex((s) => s.key === pedido.estadoApi);
  const detalle = pedido.detalle ?? [];

  const advanceLabel =
    pedido.estadoApi === "pendiente"
      ? "Confirmar apartado"
      : pedido.estadoApi === "confirmado_apartado"
        ? "Marcar listo en tienda"
        : isReadyToCharge
          ? "Cobrar y entregar"
          : "Pedido finalizado";

  const runAction = async (action: () => Promise<boolean>) => {
    setIsSubmitting(true);
    setError("");
    try {
      if (await action()) onClose();
    } catch (requestError) {
      setError(
        requestError instanceof Error
          ? requestError.message
          : "No se pudo actualizar el pedido.",
      );
    } finally {
      setIsSubmitting(false);
    }
  };

  return (
    <div
      onClick={onClose}
      className="fixed inset-0 bg-slate-900/50 backdrop-blur-xs flex items-center justify-center z-50 p-4 select-none"
    >
      <div
        role="dialog"
        aria-modal="true"
        aria-label={`Detalle del pedido ${pedido.id}`}
        onClick={(e) => e.stopPropagation()}
        className="bg-white rounded-2xl shadow-2xl w-full max-w-[600px] max-h-[90vh] overflow-hidden border border-sky-100 flex flex-col"
      >
        {/* Cabecera azul estilo Papelink POS */}
        <div className="bg-sky-700 text-white px-5 sm:px-6 py-4 flex justify-between items-center">
          <div>
            <span className="text-[10px] font-bold uppercase tracking-widest text-sky-200 block">
              Apartado desde App Móvil
            </span>
            <h2 className="text-lg font-extrabold leading-tight mt-0.5">
              Pedido {pedido.id}
            </h2>
          </div>
          <button
            type="button"
            onClick={onClose}
            aria-label="Cerrar detalle del pedido"
            className="w-8 h-8 bg-sky-800/70 hover:bg-sky-900 border border-sky-500/40 text-white rounded-lg flex items-center justify-center text-xs font-bold transition cursor-pointer"
          >
            ✕
          </button>
        </div>

        {/* Contenido desplazable */}
        <div className="p-5 sm:p-6 space-y-5 overflow-y-auto">
          {/* Cliente y Estado */}
          <div className="flex flex-col sm:flex-row sm:justify-between sm:items-start gap-3">
            <div>
              <p className="text-sm font-extrabold text-slate-900">
                {pedido.cliente}
              </p>
              <p className="text-xs text-slate-500 mt-0.5">
                Contacto:{" "}
                <span className="font-semibold text-slate-700">
                  {pedido.contacto ?? "No registrado"}
                </span>
              </p>
            </div>
            <span className="self-start text-xs font-bold text-sky-800 bg-sky-100 px-3 py-1 rounded-full border border-sky-200">
              {pedido.estado}
            </span>
          </div>

          {/* Línea de progreso (sincronizada con la app móvil) */}
          {currentStepIndex >= 0 && (
            <div className="grid grid-cols-4 gap-2 bg-slate-50 border border-slate-200 rounded-xl p-3">
              {STEPS.map((step, index) => {
                const done = index <= currentStepIndex;
                return (
                  <div key={step.key} className="text-center">
                    <div
                      className={`h-1.5 rounded-full mb-1.5 ${
                        done ? "bg-sky-600" : "bg-slate-200"
                      }`}
                    />
                    <span
                      className={`text-[10px] font-bold block ${
                        done ? "text-sky-800" : "text-slate-400"
                      }`}
                    >
                      {step.label}
                    </span>
                  </div>
                );
              })}
            </div>
          )}

          {/* Fechas */}
          <div className="grid grid-cols-1 sm:grid-cols-2 gap-3 text-xs">
            <div className="bg-sky-50/60 border border-sky-100 rounded-xl p-3">
              <span className="text-[10px] font-bold text-sky-800 block">
                Fecha de solicitud
              </span>
              <span className="font-semibold text-slate-900 mt-0.5 block">
                {pedido.fechaPedido}
              </span>
            </div>
            <div className="bg-sky-50/60 border border-sky-100 rounded-xl p-3">
              <span className="text-[10px] font-bold text-sky-800 block">
                Límite para recoger
              </span>
              <span className="font-semibold text-slate-900 mt-0.5 block">
                {pedido.fechaEntrega}
              </span>
            </div>
          </div>

          {/* Tabla detallada de productos apartados */}
          <div className="space-y-2">
            <div className="flex justify-between items-center text-xs">
              <span className="font-bold text-slate-900">
                Artículos apartados
              </span>
              <span className="text-[11px] text-slate-500 font-semibold">
                {pedido.articulosCount}{" "}
                {pedido.articulosCount === 1 ? "artículo" : "artículos"}
              </span>
            </div>

            {detalle.length > 0 ? (
              <div className="overflow-x-auto border border-sky-100 rounded-xl">
                <table className="w-full text-left text-xs border-collapse">
                  <thead>
                    <tr className="bg-sky-50/70 border-b border-sky-100 text-sky-900 font-bold text-[11px]">
                      <th className="py-2.5 px-3">Producto</th>
                      <th className="py-2.5 px-3 text-center">Cant.</th>
                      <th className="py-2.5 px-3 text-right">P. Unit.</th>
                      <th className="py-2.5 px-3 text-right">Subtotal</th>
                    </tr>
                  </thead>
                  <tbody className="divide-y divide-sky-50">
                    {detalle.map((item) => (
                      <tr key={item.producto_id} className="text-slate-800">
                        <td className="py-2.5 px-3 font-semibold text-slate-900">
                          {item.nombre}
                        </td>
                        <td className="py-2.5 px-3 text-center font-bold text-sky-700">
                          {Number(item.cantidad)}
                        </td>
                        <td className="py-2.5 px-3 text-right text-slate-600">
                          ${Number(item.precio_unitario || 0).toFixed(2)}
                        </td>
                        <td className="py-2.5 px-3 text-right font-extrabold text-slate-900">
                          ${Number(item.subtotal || 0).toFixed(2)}
                        </td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            ) : (
              <div className="bg-sky-50/50 border border-sky-100 rounded-xl p-3.5 text-xs font-semibold text-slate-800">
                {pedido.articulosResumen}
              </div>
            )}
          </div>

          {/* Total a cobrar */}
          <div className="bg-slate-900 text-white rounded-xl px-4 py-3 flex justify-between items-center">
            <span className="text-xs font-bold text-slate-300">
              Total a cobrar en tienda
            </span>
            <span className="text-xl font-black font-mono text-emerald-400">
              ${Number(pedido.total || 0).toFixed(2)} MXN
            </span>
          </div>

          {/* Selector de método de pago cuando está listo para cobrar */}
          {isReadyToCharge && (
            <div className="space-y-1.5">
              <span className="block text-[11px] font-bold text-slate-700">
                Forma de pago para cobrar este apartado
              </span>
              <div className="grid grid-cols-3 gap-2">
                {METODOS.map((m) => (
                  <button
                    key={m.id}
                    type="button"
                    onClick={() => setMetodo(m.id)}
                    className={`py-2 px-2 rounded-xl text-xs font-bold border transition cursor-pointer ${
                      metodo === m.id
                        ? "bg-sky-600 text-white border-sky-600 shadow-xs"
                        : "bg-white text-slate-700 border-slate-200 hover:bg-sky-50"
                    }`}
                  >
                    {m.label}
                  </button>
                ))}
              </div>
            </div>
          )}

          {/* Botones de acción */}
          <div className="grid grid-cols-1 sm:grid-cols-2 gap-3 pt-1">
            <button
              type="button"
              disabled={!isActive || isSubmitting}
              onClick={() => void runAction(onCancel)}
              className="py-2.5 px-4 border border-rose-200 rounded-xl text-xs font-bold text-rose-700 bg-white hover:bg-rose-50 transition text-center cursor-pointer disabled:opacity-40 disabled:cursor-not-allowed"
            >
              Cancelar pedido (devuelve stock)
            </button>
            <button
              type="button"
              disabled={!isActive || isSubmitting}
              onClick={() => void runAction(() => onAdvance(metodo))}
              className={`py-2.5 px-4 text-white rounded-xl text-xs font-extrabold transition text-center shadow-xs cursor-pointer disabled:opacity-40 disabled:cursor-not-allowed ${
                isReadyToCharge
                  ? "bg-emerald-600 hover:bg-emerald-700"
                  : "bg-sky-600 hover:bg-sky-700"
              }`}
            >
              {isSubmitting ? "Procesando..." : advanceLabel}
            </button>
          </div>

          {error && (
            <p role="alert" className="text-xs font-semibold text-rose-600">
              {error}
            </p>
          )}
        </div>
      </div>
    </div>
  );
};