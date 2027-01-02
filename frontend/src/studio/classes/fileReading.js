export function readAsDataUrl(file) {
	return new Promise(function (resolve, reject) {
		const reader = new FileReader();
		reader.onload = function () {
			resolve(reader.result);
		};
		reader.onerror = function () {
			reject(reader.error);
		};
		reader.readAsDataURL(file);
	});
}

export function formatBytes(bytes) {
	if (bytes === null || bytes === undefined) {
		return '';
	}
	const megabytes = bytes / (1024 * 1024);
	if (megabytes >= 1024) {
		return (megabytes / 1024).toFixed(1).replace('.', ',') + ' GB';
	}
	return megabytes.toFixed(1).replace('.', ',') + ' MB';
}

export function today() {
	const now = new Date();
	const month = String(now.getMonth() + 1).padStart(2, '0');
	const day = String(now.getDate()).padStart(2, '0');
	return now.getFullYear() + '-' + month + '-' + day;
}

export function formatDate(isoDate) {
	if (!isoDate) {
		return '';
	}
	const parts = isoDate.substring(0, 10).split('-');
	return parts[2] + '/' + parts[1] + '/' + parts[0];
}

export function downloadBlob(blob, name) {
	const address = URL.createObjectURL(blob);
	const link = document.createElement('a');
	link.href = address;
	link.download = name;
	link.click();
	// El navegador toma el contenido después del clic.
	setTimeout(() => URL.revokeObjectURL(address), 60000);
}
