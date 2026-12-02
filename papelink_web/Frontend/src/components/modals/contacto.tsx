import React, { useEffect, useRef } from "react";

interface ContactoModalProps {
  isOpen: boolean;
  onClose: () => void;
}

const TEAM_MEMBERS: readonly string[] = [
  "Jose Alejandro Kantun Mukul",
  "Angel de Jesus Arizmendi Reyes",
  "Luis Angel Peraza Cupul",
  "Carlos Said Loria Gil",
];

export const ContactoModal: React.FC<ContactoModalProps> = ({
  isOpen,
  onClose,
}) => {
  const closeButtonRef = useRef<HTMLButtonElement>(null);

  useEffect(() => {
    if (!isOpen) return;

    const previousOverflow = document.body.style.overflow;
    document.body.style.overflow = "hidden";
    closeButtonRef.current?.focus();

    const handleKeyDown = (event: KeyboardEvent) => {
      if (event.key === "Escape") {
        onClose();
      }
    };

    window.addEventListener("keydown", handleKeyDown);

    return () => {
      document.body.style.overflow = previousOverflow;
      window.removeEventListener("keydown", handleKeyDown);
    };
  }, [isOpen, onClose]);

  if (!isOpen) {
    return null;
  }

  return (
    <div
      role="dialog"
      aria-modal="true"
      aria-labelledby="contact-modal-title"
      aria-describedby="contact-modal-description"
      onClick={onClose}
      className="fixed inset-0 z-50 flex items-center justify-center bg-slate-900/40 backdrop-blur-[2px] p-4"
    >
      <div
        onClick={(e) => e.stopPropagation()}
        className="relative bg-white w-full max-w-[400px] rounded-3xl shadow-xl border border-blue-100 p-7 sm:p-8 select-text"
      >
        <button
          ref={closeButtonRef}
          type="button"
          onClick={onClose}
          aria-label="Cerrar ventana de contacto"
          className="absolute top-5 right-5 text-gray-400 hover:text-gray-600 hover:bg-gray-100 focus:outline-none focus:ring-2 focus:ring-blue-500 rounded-full p-1.5 transition cursor-pointer"
        >
          <svg
            aria-hidden="true"
            className="w-5 h-5"
            fill="none"
            stroke="currentColor"
            viewBox="0 0 24 24"
          >
            <path
              strokeLinecap="round"
              strokeLinejoin="round"
              strokeWidth="2"
              d="M6 18L18 6M6 6l12 12"
            />
          </svg>
        </button>

        <div className="w-14 h-14 rounded-2xl bg-blue-600 flex items-center justify-center shadow-sm mb-5">
          <svg
            aria-hidden="true"
            className="w-7 h-7 text-white"
            fill="currentColor"
            viewBox="0 0 24 24"
          >
            <path d="M12 12.75c1.63 0 3.07.39 4.24.9 1.08.48 1.76 1.56 1.76 2.73V18H6v-1.61c0-1.18.68-2.26 1.76-2.73 1.17-.52 2.61-.91 4.24-.91zM12 11a3 3 0 100-6 3 3 0 000 6zm-7.5 1.5a2 2 0 100-4 2 2 0 000 4zm15 0a2 2 0 100-4 2 2 0 000 4zM4.5 14c-1.33 0-3.5.67-3.5 2v2h3.5v-1.61c0-.87.29-1.68.78-2.34-.25-.03-.52-.05-.78-.05zm15 0c-.26 0-.53.02-.78.05.49.66.78 1.47.78 2.34V18H23v-2c0-1.33-2.17-2-3.5-2z" />
          </svg>
        </div>

        <h3
          id="contact-modal-title"
          className="text-2xl font-bold text-gray-900 tracking-tight mb-1.5"
        >
          Somos LuminaLabs
        </h3>
        <p id="contact-modal-description" className="text-sm text-gray-500">
          Los encargados de la aplicación de Papelink.
        </p>

        <hr className="my-5 border-gray-200" />

        <h4 className="text-sm font-bold text-blue-600 mb-4">Nuestro equipo</h4>

        <ul className="space-y-3.5">
          {TEAM_MEMBERS.map((member) => (
            <li
              key={member}
              className="flex items-center gap-3 text-sm text-gray-800 font-medium"
            >
              <svg
                aria-hidden="true"
                className="w-5 h-5 text-blue-600 shrink-0"
                fill="none"
                stroke="currentColor"
                viewBox="0 0 24 24"
              >
                <path
                  strokeLinecap="round"
                  strokeLinejoin="round"
                  strokeWidth="1.8"
                  d="M15.75 6a3.75 3.75 0 11-7.5 0 3.75 3.75 0 017.5 0zM4.5 20.118a7.5 7.5 0 0115 0A17.933 17.933 0 0112 21.75c-2.676 0-5.216-.584-7.5-1.632z"
                />
              </svg>
              <span>{member}</span>
            </li>
          ))}
        </ul>
      </div>
    </div>
  );
};