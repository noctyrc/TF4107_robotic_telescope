clear; clc; close all;

p = params();
t = 0:p.sim.dt:p.sim.t_end;
N_steps = numel(t);

% Nilai awal target langit [deg] & offset slew [deg]
def_ra_deg  = rad2deg(p.target.ra_rad);
def_dec_deg = rad2deg(p.target.dec_rad);
def_az_off  = rad2deg(p.target.init_offset_rad(1));
def_alt_off = rad2deg(p.target.init_offset_rad(2));

% Nilai awal PID [Az; Alt] dari params()
def_pid_az  = struct('Kp', p.ctrl.Kp(1), 'Ki', p.ctrl.Ki(1), 'Kd', p.ctrl.Kd(1), 'tau_d', 0.05);
def_pid_alt = struct('Kp', p.ctrl.Kp(2), 'Ki', p.ctrl.Ki(2), 'Kd', p.ctrl.Kd(2), 'tau_d', 0.05);

fig = figure('Name', 'Altazimuth Telescope PID Simulation', 'Position', [80, 80, 1260, 720]);

% 1. Lintasan Azimuth - Altitude (kiri)
ax1 = subplot(2, 2, [1, 3]);
ax1.Position = [0.06, 0.12, 0.30, 0.78];
grid(ax1, 'on');
xlabel(ax1, 'Azimuth (deg)');
ylabel(ax1, 'Altitude (deg)');
title(ax1, 'Lintasan Langit Az-Alt');

% 2. Respon sudut waktu (tengah atas)
ax2 = subplot(2, 2, 2);
ax2.Position = [0.41, 0.56, 0.27, 0.34];
grid(ax2, 'on');
xlabel(ax2, 'Waktu (s)');
ylabel(ax2, 'Sudut (deg)');
title(ax2, 'Respon Az & Alt (PID)');

% 3. Tracking error dalam arcsec (tengah bawah)
ax3 = subplot(2, 2, 4);
ax3.Position = [0.41, 0.12, 0.27, 0.34];
grid(ax3, 'on');
xlabel(ax3, 'Waktu (s)');
ylabel(ax3, 'Error (arcsec)');
title(ax3, 'Tracking Error (t >= t_{eval})');

% 4. Panel input & ringkasan (kanan)
panel = uipanel(fig, ...
    'Title', 'Target & Gain PID', ...
    'FontWeight', 'bold', ...
    'Position', [0.71, 0.08, 0.27, 0.84]);

uicontrol(panel, 'Style', 'text', 'Units', 'normalized', ...
    'Position', [0.05, 0.90, 0.44, 0.045], 'String', 'RA (deg):', 'HorizontalAlignment', 'left');
edit_ra = uicontrol(panel, 'Style', 'edit', 'Units', 'normalized', ...
    'Position', [0.51, 0.90, 0.44, 0.05], 'String', num2str(def_ra_deg));

uicontrol(panel, 'Style', 'text', 'Units', 'normalized', ...
    'Position', [0.05, 0.84, 0.44, 0.045], 'String', 'Dec (deg):', 'HorizontalAlignment', 'left');
edit_dec = uicontrol(panel, 'Style', 'edit', 'Units', 'normalized', ...
    'Position', [0.51, 0.84, 0.44, 0.05], 'String', num2str(def_dec_deg));

uicontrol(panel, 'Style', 'text', 'Units', 'normalized', ...
    'Position', [0.05, 0.785, 0.36, 0.04], 'String', 'Gain PID', 'FontWeight', 'bold', 'HorizontalAlignment', 'left');
uicontrol(panel, 'Style', 'text', 'Units', 'normalized', ...
    'Position', [0.44, 0.785, 0.24, 0.04], 'String', 'Azimuth', 'FontWeight', 'bold', 'HorizontalAlignment', 'center');
uicontrol(panel, 'Style', 'text', 'Units', 'normalized', ...
    'Position', [0.71, 0.785, 0.24, 0.04], 'String', 'Altitude', 'FontWeight', 'bold', 'HorizontalAlignment', 'center');

make_pid_row = @(lbl, y_pos, va, vb) deal( ...
    uicontrol(panel, 'Style', 'text', 'Units', 'normalized', 'Position', [0.05, y_pos, 0.36, 0.045], 'String', lbl, 'HorizontalAlignment', 'left'), ...
    uicontrol(panel, 'Style', 'edit', 'Units', 'normalized', 'Position', [0.44, y_pos, 0.24, 0.048], 'String', num2str(va)), ...
    uicontrol(panel, 'Style', 'edit', 'Units', 'normalized', 'Position', [0.71, y_pos, 0.24, 0.048], 'String', num2str(vb)) ...
);

[~, edit_kp_az, edit_kp_alt] = make_pid_row('Kp:',    0.725, def_pid_az.Kp,    def_pid_alt.Kp);
[~, edit_ki_az, edit_ki_alt] = make_pid_row('Ki:',    0.670, def_pid_az.Ki,    def_pid_alt.Ki);
[~, edit_kd_az, edit_kd_alt] = make_pid_row('Kd:',    0.615, def_pid_az.Kd,    def_pid_alt.Kd);
[~, edit_td_az, edit_td_alt] = make_pid_row('tau_d:', 0.560, def_pid_az.tau_d, def_pid_alt.tau_d);

btn_run = uicontrol(panel, 'Style', 'pushbutton', 'Units', 'normalized', ...
    'Position', [0.05, 0.485, 0.58, 0.058], 'String', 'Run Simulasi', 'FontWeight', 'bold');
btn_rst = uicontrol(panel, 'Style', 'pushbutton', 'Units', 'normalized', ...
    'Position', [0.65, 0.485, 0.30, 0.058], 'String', 'Reset');

info_box = uicontrol(panel, 'Style', 'text', 'Units', 'normalized', ...
    'Position', [0.05, 0.02, 0.90, 0.44], ...
    'HorizontalAlignment', 'left', 'FontName', 'FixedWidth', 'FontSize', 8.5, 'String', '');

sim_data = struct( ...
    'p', p, 't', t, 'N_steps', N_steps, ...
    'ax1', ax1, 'ax2', ax2, 'ax3', ax3, ...
    'edit_ra', edit_ra, 'edit_dec', edit_dec, ...
    'edit_kp_az', edit_kp_az, 'edit_ki_az', edit_ki_az, 'edit_kd_az', edit_kd_az, 'edit_td_az', edit_td_az, ...
    'edit_kp_alt', edit_kp_alt, 'edit_ki_alt', edit_ki_alt, 'edit_kd_alt', edit_kd_alt, 'edit_td_alt', edit_td_alt, ...
    'def_ra_deg', def_ra_deg, 'def_dec_deg', def_dec_deg, ...
    'def_az_off', def_az_off, 'def_alt_off', def_alt_off, ...
    'def_pid_az', def_pid_az, 'def_pid_alt', def_pid_alt, ...
    'info_box', info_box ...
);

all_edits = [edit_ra, edit_dec, edit_kp_az, edit_ki_az, edit_kd_az, edit_td_az, ...
             edit_kp_alt, edit_ki_alt, edit_kd_alt, edit_td_alt];
btn_run.Callback = @(~, ~) update_simulation(sim_data);
btn_rst.Callback = @(~, ~) reset_defaults(sim_data);
for h = all_edits
    h.Callback = @(~, ~) update_simulation(sim_data);
end

update_simulation(sim_data);

function reset_defaults(d)
    d.edit_ra.String     = num2str(d.def_ra_deg);
    d.edit_dec.String    = num2str(d.def_dec_deg);
    d.edit_kp_az.String  = num2str(d.def_pid_az.Kp);
    d.edit_ki_az.String  = num2str(d.def_pid_az.Ki);
    d.edit_kd_az.String  = num2str(d.def_pid_az.Kd);
    d.edit_td_az.String  = num2str(d.def_pid_az.tau_d);
    d.edit_kp_alt.String = num2str(d.def_pid_alt.Kp);
    d.edit_ki_alt.String = num2str(d.def_pid_alt.Ki);
    d.edit_kd_alt.String = num2str(d.def_pid_alt.Kd);
    d.edit_td_alt.String = num2str(d.def_pid_alt.tau_d);
    update_simulation(d);
end

function update_simulation(d)
    rng(42);
    p = d.p;
    t = d.t;
    dt = p.sim.dt;
    N = d.N_steps;

    ra  = deg2rad(parse_edit_or_default(d.edit_ra,  d.def_ra_deg));
    dec = deg2rad(parse_edit_or_default(d.edit_dec, d.def_dec_deg));

    pid_cfg = struct( ...
        'Kp',    [parse_edit_or_default(d.edit_kp_az, d.def_pid_az.Kp); ...
                  parse_edit_or_default(d.edit_kp_alt, d.def_pid_alt.Kp)], ...
        'Ki',    [parse_edit_or_default(d.edit_ki_az, d.def_pid_az.Ki); ...
                  parse_edit_or_default(d.edit_ki_alt, d.def_pid_alt.Ki)], ...
        'Kd',    [parse_edit_or_default(d.edit_kd_az, d.def_pid_az.Kd); ...
                  parse_edit_or_default(d.edit_kd_alt, d.def_pid_alt.Kd)], ...
        'tau_d', [max(parse_edit_or_default(d.edit_td_az, d.def_pid_az.tau_d), 1e-4); ...
                  max(parse_edit_or_default(d.edit_td_alt, d.def_pid_alt.tau_d), 1e-4)] ...
    );
    pid_state = [];

    [az0, alt0] = radec_to_azalt(ra, dec, p.target.lst0_rad, p.site.phi, p.site.omega_sid);
    q  = [az0; alt0] + deg2rad([d.def_az_off; d.def_alt_off]);
    dq = [0; 0];

    q_hist     = zeros(2, N);
    q_ref_hist = zeros(2, N);
    err_arcsec = zeros(2, N);
    tau_hist   = zeros(2, N);

    for k = 1:N
        tk  = t(k);
        LST = p.target.lst0_rad + p.site.omega_sid * tk;

        [az_ref, alt_ref] = radec_to_azalt(ra, dec, LST, p.site.phi, p.site.omega_sid);
        q_ref = [az_ref; alt_ref];

        err = q_ref - q;
        err(1) = atan2(sin(err(1)), cos(err(1)));

        [tau, pid_state] = pid_controller(err, dt, pid_cfg, pid_state, p.act.tau_max);
        [ddq, ~, ~] = telescope_plant(tau, dq, tk, p);

        dq = dq + ddq * dt;
        q  = q  + dq * dt;

        q_hist(:, k)     = q;
        q_ref_hist(:, k) = q_ref;
        err_arcsec(:, k) = rad2deg(err) * 3600;
        tau_hist(:, k)   = tau;
    end

    idx_eval = t >= p.sim.t_track_eval;
    rms_az   = rms(err_arcsec(1, idx_eval));
    rms_alt  = rms(err_arcsec(2, idx_eval));

    az_ref_deg  = rad2deg(unwrap(q_ref_hist(1, :)));
    az_act_deg  = rad2deg(unwrap(q_hist(1, :)));
    alt_ref_deg = rad2deg(q_ref_hist(2, :));
    alt_act_deg = rad2deg(q_hist(2, :));

    cla(d.ax1);
    plot(d.ax1, az_ref_deg, alt_ref_deg, '--k', 'LineWidth', 1.4); hold(d.ax1, 'on');
    plot(d.ax1, az_act_deg, alt_act_deg, 'b',   'LineWidth', 1.6);
    plot(d.ax1, az_act_deg(1), alt_act_deg(1), 'go', 'MarkerSize', 7, 'LineWidth', 1.5);
    plot(d.ax1, az_ref_deg(end), alt_ref_deg(end), 'rx', 'MarkerSize', 8, 'LineWidth', 1.8);
    grid(d.ax1, 'on');
    xlabel(d.ax1, 'Azimuth (deg)');
    ylabel(d.ax1, 'Altitude (deg)');
    title(d.ax1, 'Lintasan Langit Az-Alt');
    legend(d.ax1, 'Ref', 'Aktual', 'Start', 'End Ref', 'Location', 'best');

    cla(d.ax2);
    plot(d.ax2, t, az_ref_deg,  'k--', 'LineWidth', 1.2); hold(d.ax2, 'on');
    plot(d.ax2, t, az_act_deg,  'b',   'LineWidth', 1.5);
    plot(d.ax2, t, alt_ref_deg, 'r--', 'LineWidth', 1.2);
    plot(d.ax2, t, alt_act_deg, 'g',   'LineWidth', 1.5);
    grid(d.ax2, 'on');
    xlabel(d.ax2, 'Waktu (s)');
    ylabel(d.ax2, 'Sudut (deg)');
    title(d.ax2, 'Respon Az & Alt (PID)');
    legend(d.ax2, 'Az ref', 'Az act', 'Alt ref', 'Alt act', 'Location', 'best');

    cla(d.ax3);
    plot(d.ax3, t(idx_eval), err_arcsec(1, idx_eval), 'b', 'LineWidth', 1.3); hold(d.ax3, 'on');
    plot(d.ax3, t(idx_eval), err_arcsec(2, idx_eval), 'g', 'LineWidth', 1.3);
    grid(d.ax3, 'on');
    xlabel(d.ax3, 'Waktu (s)');
    ylabel(d.ax3, 'Error (arcsec)');
    title(d.ax3, sprintf('Tracking Error (t >= %.0f s)', p.sim.t_track_eval));
    legend(d.ax3, 'Err Az', 'Err Alt', 'Location', 'best');

    d.info_box.String = {
        sprintf('Site    : %.2f deg', p.site.lat_deg)
        sprintf('RMS Err : (%.1f, %.1f) arcsec', rms_az, rms_alt)
        sprintf('Max|tau|: (%.1f, %.1f) N.m', max(abs(tau_hist(1,:))), max(abs(tau_hist(2,:))))
        ''
        '--- PID Az ---'
        sprintf('Kp=%.3g Ki=%.3g Kd=%.3g', pid_cfg.Kp(1), pid_cfg.Ki(1), pid_cfg.Kd(1))
        ''
        '--- PID Alt ---'
        sprintf('Kp=%.3g Ki=%.3g Kd=%.3g', pid_cfg.Kp(2), pid_cfg.Ki(2), pid_cfg.Kd(2))
        ''
        sprintf('dt=%.3g t_end=%.1f s', dt, p.sim.t_end)
    };
end

function val = parse_edit_or_default(ctrl, def_val)
    val = str2double(strtrim(ctrl.String));
    if isnan(val) || ~isfinite(val)
        val = def_val;
        ctrl.String = num2str(val);
    end
end
