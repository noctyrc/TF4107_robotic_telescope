function [az, alt, daz, dalt] = radec_to_azalt(ra, dec, lst, phi, omega_sid)

H = lst - ra;

sin_alt = sin(phi) * sin(dec) + cos(phi) * cos(dec) * cos(H);
sin_alt = max(min(sin_alt, 1.0), -1.0);
alt = asin(sin_alt);

y_az = -cos(dec) * sin(H);
x_az = sin(dec) - sin(alt) * sin(phi);
az = mod(atan2(y_az, x_az), 2 * pi);

cos_alt = max(cos(alt), 1e-4);
dalt = -(cos(phi) * cos(dec) * sin(H) / cos_alt) * omega_sid;
daz  = omega_sid * (sin(phi) + cos(phi) * tan(alt) * cos(az));
end
