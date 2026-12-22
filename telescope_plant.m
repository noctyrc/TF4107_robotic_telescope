function [ddq, tau_fric, d_wind] = telescope_plant(tau, dq, t, p)

tau_c = p.fric.tau_c;
tau_s = p.fric.tau_s;
v_s   = p.fric.v_stribeck;
eps_s = p.fric.eps_sign;

tau_fric = (tau_c + (tau_s - tau_c) .* exp(-(dq ./ v_s).^2)) .* tanh(dq ./ eps_s);

if t >= p.wind.t_start && t <= p.wind.t_end
    d_wind = p.wind.amp_sin .* sin(p.wind.freq_rad_s .* t) + ...
        p.wind.amp_noise .* randn(2, 1);
else
    d_wind = p.wind.bg_noise .* randn(2, 1);
end

ddq = (tau - p.mech.b .* dq - tau_fric - d_wind) ./ p.mech.J;
end
