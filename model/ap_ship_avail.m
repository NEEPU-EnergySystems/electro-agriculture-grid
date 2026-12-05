function a = ap_ship_avail(P, dkm, H)
%AP_SHIP_AVAIL Availability of shipments during an event (preparation and transit time, distance decay)
lead = 24*(P.grid.leadDays + dkm/P.grid.railKmDay);
a = max(0, H - lead)/H*exp(-dkm/P.grid.reachKm);
end
