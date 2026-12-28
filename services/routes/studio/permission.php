<?php

use helena\classes\Session;

/** Devuelve la respuesta de rechazo, o null si se puede seguir. */
function CheckStudioAccess()
{
	if ($app = Session::CheckIsMegaUser())
		return $app;
	return Session::CheckReadonlyForMaintenanceService();
}
