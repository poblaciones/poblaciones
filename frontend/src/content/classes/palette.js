// Única fuente de color de los temas. La clave es la que guarda cada tema (lgr_palette).
const PALETTE = {
	celeste: { fondo: '#dbeff8', claro: '#a0d6eb', medio: '#5bb8dd', oscuro: '#0b5c80' },
	verde: { fondo: '#dcf2ea', claro: '#a2ddc8', medio: '#5fc4a0', oscuro: '#155c47' },
	lila: { fondo: '#ebe7fa', claro: '#cac0f0', medio: '#a493e6', oscuro: '#43328f' },
	durazno: { fondo: '#faece4', claro: '#f0cdb7', medio: '#e6a883', oscuro: '#8c4a27' },
	oliva: { fondo: '#eef4dd', claro: '#d4e3a5', medio: '#b4cf63', oscuro: '#55701b' },
	amarillo: { fondo: '#fcf1d7', claro: '#f6da96', medio: '#f0c04a', oscuro: '#7a5806' },
	turquesa: { fondo: '#d8f2ef', claro: '#92d3cd', medio: '#2b9c9e', oscuro: '#0c524f' },
	indigo: { fondo: '#e4e9fb', claro: '#adbbef', medio: '#5478d8', oscuro: '#2a3a7f' },
	arena: { fondo: '#f4eee2', claro: '#cfc3a6', medio: '#a4946e', oscuro: '#564425' },
	pizarra: { fondo: '#e7edf0', claro: '#b3c4cc', medio: '#7d98a5', oscuro: '#2c4450' }
};

// Para elegir el color de un tema en el paquete de categorías.
export const PALETTE_OPTIONS = [
	{ Id: 'celeste', Caption: 'Celeste' },
	{ Id: 'verde', Caption: 'Verde' },
	{ Id: 'lila', Caption: 'Lila' },
	{ Id: 'durazno', Caption: 'Durazno' },
	{ Id: 'oliva', Caption: 'Oliva' },
	{ Id: 'amarillo', Caption: 'Amarillo' },
	{ Id: 'turquesa', Caption: 'Turquesa' },
	{ Id: 'indigo', Caption: 'Índigo' },
	{ Id: 'arena', Caption: 'Arena' },
	{ Id: 'pizarra', Caption: 'Pizarra' }
];

export function paletteOf(name) {
	if (PALETTE[name]) {
		return PALETTE[name];
	}
	return PALETTE.pizarra;
}
