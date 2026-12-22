function [tau, state] = pid_controller(err, dt, pid_cfg, state, tau_max)

if isempty(state)
    state = struct( ...
        'int_err',  zeros(2, 1), ...
        'prev_err', zeros(2, 1), ...
        'd_err_f',  zeros(2, 1), ...
        'has_prev', false ...
        );
end

Kp = pid_cfg.Kp(:);
Ki = pid_cfg.Ki(:);
Kd = pid_cfg.Kd(:);
if isfield(pid_cfg, 'tau_d')
    tau_d = max(pid_cfg.tau_d(:), 1e-4);
else
    tau_d = 0.05 * ones(2, 1);
end
tau_max = tau_max(:);

alpha_d = dt ./ (tau_d + dt);
if state.has_prev
    d_err_raw = (err - state.prev_err) / dt;
else
    d_err_raw = zeros(2, 1);
end
d_err_f = (1 - alpha_d) .* state.d_err_f + alpha_d .* d_err_raw;

tau_cmd = Kp .* err + Ki .* state.int_err + Kd .* d_err_f;
tau     = max(min(tau_cmd, tau_max), -tau_max);

for i = 1:2
    sat = abs(tau_cmd(i)) >= tau_max(i);
    opp = (tau_cmd(i) > 0 && err(i) < 0) || (tau_cmd(i) < 0 && err(i) > 0);
    if ~sat || opp
        state.int_err(i) = state.int_err(i) + err(i) * dt;
    end
end

state.prev_err = err;
state.d_err_f  = d_err_f;
state.has_prev = true;
end
