import { Dialogs } from './core/dialogs.js';
import { Http } from './core/http.js';
import { CaptureZoom } from './help/capture_zoom.js';
import { HelpCards } from './help/help_cards.js';
import { HelpEditor } from './help/help_editor.js';
import { HelpSearch } from './help/help_search.js';
import { HelpSurvey } from './help/help_survey.js';
import { HelpReader } from './help/help_reader.js';
import { TopicsDisclosure } from './help/page_outline.js';

const services = {
	http: new Http(window, document.body.dataset.ayCsrf),
	dialogs: new Dialogs(document),
};

function Start(selector, create, root = document) {
	for (const element of root.querySelectorAll(selector)) {
		create(element);
	}
}

Start('[data-ay-help-search]', (form) => new HelpSearch(form, services));
Start('[data-ay-help-topics]', (details) => new TopicsDisclosure(details));
Start('[data-ay-help-cards]', (root) => new HelpCards(root));

/** Lo que hay que activar en la página y en cada artículo que se le suma. */
function StartArticle(root) {
	Start('[data-ay-help-survey]', (section) => new HelpSurvey(section, services), root);
	Start('[data-ay-capture]', (button) => new CaptureZoom(button, services), root);
}

StartArticle(document);
Start('[data-ay-reader]', (root) => new HelpReader(root, services, StartArticle));
Start('[data-ay-help-editor]', (article) => new HelpEditor(article, services));
