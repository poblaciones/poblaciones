export function startAnalytics(key, router) {
	if (!key) {
		return;
	}
	const script = document.createElement('script');
	script.async = true;
	script.src = 'https://www.googletagmanager.com/gtag/js?id=' + encodeURIComponent(key);
	document.head.appendChild(script);

	window.dataLayer = window.dataLayer || [];
	// Google exige que se guarde el objeto «arguments», no un arreglo.
	window.gtag = function () {
		window.dataLayer.push(arguments);
	};
	window.gtag('js', new Date());
	window.gtag('config', key, { send_page_view: false });
	sendPageView(router.currentRoute);
	router.afterEach(function (to, from) {
		if (to.path !== from.path) {
			sendPageView(to);
		}
	});
}

function sendPageView(route) {
	window.gtag('event', 'page_view', { page_path: route.fullPath });
}
