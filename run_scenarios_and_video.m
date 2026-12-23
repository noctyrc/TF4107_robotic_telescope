clear; clc; close all;

base_p = params();
scs    = scenarios();
n_sc   = numel(scs);

if n_sc == 0
    error('scenarios() mengembalikan array kosong.');
end

res = repmat(struct( ...
    'name', '', ...
    'desc', '', ...
    'p', [], ...
    't', [], ...
    'q_ref', [], ...
    'q_act', [], ...
    'err_arcsec', [], ...
    'tau', [], ...
    'rms_az', 0, ...
    'rms_alt', 0, ...
    'max_tau', 0 ...
), n_sc, 1);

for s = 1:n_sc
    sc = scs(s);

    if isfield(sc, 'seed') && ~isempty(sc.seed)
        rng(sc.seed);
    else
        rng(100 + s);
    end

    if isfield(sc, 'p') && ~isempty(sc.p)
        p = sc.p;
    else
        p = base_p;
        if isfield(sc, 'init_offset_deg') && ~isempty(sc.init_offset_deg)
            p.target.init_offset_rad = deg2rad(sc.init_offset_deg(:));
        end
        if isfield(sc, 'kp_scale') && ~isempty(sc.kp_scale)
            p.ctrl.Kp = p.ctrl.Kp .* sc.kp_scale(:);
        end
        if isfield(sc, 'ki_scale') && ~isempty(sc.ki_scale)
            p.ctrl.Ki = p.ctrl.Ki .* sc.ki_scale(:);
        end
        if isfield(sc, 'kd_scale') && ~isempty(sc.kd_scale)
            p.ctrl.Kd = p.ctrl.Kd .* sc.kd_scale(:);
        end
        if isfield(sc, 'wind_amp_sin') && ~isempty(sc.wind_amp_sin)
            p.wind.amp_sin = sc.wind_amp_sin(:);
        end
        if isfield(sc, 'wind_amp_noise') && ~isempty(sc.wind_amp_noise)
            p.wind.amp_noise = sc.wind_amp_noise(:);
        end
        if isfield(sc, 'wind_active') && ~sc.wind_active
            p.wind.amp_sin   = [0; 0];
            p.wind.amp_noise = [0; 0];
            p.wind.bg_noise  = [0; 0];
        end
    end

    dt = p.sim.dt;
    t  = 0:dt:p.sim.t_end;
    N  = numel(t);

    pid_cfg = struct( ...
        'Kp',    p.ctrl.Kp(:), ...
        'Ki',    p.ctrl.Ki(:), ...
        'Kd',    p.ctrl.Kd(:), ...
        'tau_d', [0.05; 0.05] ...
    );
    pid_state = [];

    [az0, alt0] = radec_to_azalt( ...
        p.target.ra_rad, p.target.dec_rad, p.target.lst0_rad, ...
        p.site.phi, p.site.omega_sid);

    q  = [az0; alt0] + p.target.init_offset_rad(:);
    dq = [0; 0];

    q_ref_hist = zeros(2, N);
    q_act_hist = zeros(2, N);
    err_arcsec = zeros(2, N);
    tau_hist   = zeros(2, N);

    for k = 1:N
        tk  = t(k);
        LST = p.target.lst0_rad + p.site.omega_sid * tk;

        [az_r, alt_r] = radec_to_azalt( ...
            p.target.ra_rad, p.target.dec_rad, LST, ...
            p.site.phi, p.site.omega_sid);
        qr = [az_r; alt_r];

        err = qr - q;
        err(1) = atan2(sin(err(1)), cos(err(1)));

        [tau, pid_state] = pid_controller(err, dt, pid_cfg, pid_state, p.act.tau_max(:));
        [ddq, ~, ~] = telescope_plant(tau, dq, tk, p);

        dq = dq + ddq * dt;
        q  = q  + dq * dt;

        q_ref_hist(:, k) = qr;
        q_act_hist(:, k) = q;
        err_arcsec(:, k) = rad2deg(err) * 3600;
        tau_hist(:, k)   = tau;
    end

    idx_eval = t >= p.sim.t_track_eval;
    sc_name  = iff(isfield(sc, 'name') && ~isempty(sc.name), sc.name, sprintf('S%d', s));
    sc_desc  = iff(isfield(sc, 'desc') && ~isempty(sc.desc), sc.desc, '');

    res(s).name       = sc_name;
    res(s).desc       = sc_desc;
    res(s).p          = p;
    res(s).t          = t;
    res(s).q_ref      = q_ref_hist;
    res(s).q_act      = q_act_hist;
    res(s).err_arcsec = err_arcsec;
    res(s).tau        = tau_hist;
    res(s).rms_az     = rms(err_arcsec(1, idx_eval));
    res(s).rms_alt    = rms(err_arcsec(2, idx_eval));
    res(s).max_tau    = max(abs(tau_hist(:)));

    fprintf('[%s] RMS (Az, Alt): (%.2f, %.2f) arcsec | Max |tau|: %.2f N.m\n', ...
        res(s).name, res(s).rms_az, res(s).rms_alt, res(s).max_tau);
end

%% Palet Dark Theme (Nordic Night / Deep Sea)
theme.bg_fig   = [0.06, 0.08, 0.11];
theme.bg_axes  = [0.10, 0.13, 0.18];
theme.fg_text  = [0.88, 0.92, 0.96];
theme.grid_col = [0.22, 0.27, 0.35];
theme.palette  = [
    0.29, 0.76, 1.00;  % Sky / Cyan
    0.34, 0.90, 0.69;  % Mint
    1.00, 0.68, 0.28;  % Amber
    0.85, 0.48, 1.00;  % Violet
    1.00, 0.42, 0.48;  % Coral
];

t_ref = res(1).t;
t_eval_start = res(1).p.sim.t_track_eval;

fig = figure('Name', 'Multi-Scenario Comparison', 'Color', theme.bg_fig, 'Position', [80, 80, 1140, 760]);
colors = theme.palette(mod(0:n_sc-1, size(theme.palette,1)) + 1, :);

% 1. Trajektori posisi aktual
ax1 = subplot(3, 1, 1); hold(ax1, 'on'); grid(ax1, 'on');
for s = 1:n_sc
    az_deg  = rad2deg(unwrap(res(s).q_act(1, :)));
    alt_deg = rad2deg(res(s).q_act(2, :));
    plot(ax1, res(s).t, az_deg,  '-',  'Color', colors(s,:), 'LineWidth', 1.6, ...
        'DisplayName', [res(s).name ' Az']);
    plot(ax1, res(s).t, alt_deg, '--', 'Color', colors(s,:), 'LineWidth', 1.3, ...
        'DisplayName', [res(s).name ' Alt']);
end
ylabel(ax1, 'Sudut (deg)');
title(ax1, 'Trajektori Posisi Aktual (Az & Alt)');
lgd1 = legend(ax1, 'Location', 'eastoutside');
style_dark_axes(ax1, lgd1, theme);

% 2. Tracking error (arcsec)
ax2 = subplot(3, 1, 2); hold(ax2, 'on'); grid(ax2, 'on');
for s = 1:n_sc
    idx_s = res(s).t >= res(s).p.sim.t_track_eval;
    plot(ax2, res(s).t(idx_s), res(s).err_arcsec(1, idx_s), '-',  'Color', colors(s,:), 'LineWidth', 1.3, ...
        'DisplayName', [res(s).name ' Err Az']);
    plot(ax2, res(s).t(idx_s), res(s).err_arcsec(2, idx_s), '--', 'Color', colors(s,:), 'LineWidth', 1.1, ...
        'DisplayName', [res(s).name ' Err Alt']);
end
ylabel(ax2, 'Error (arcsec)');
title(ax2, sprintf('Tracking Error (t >= %.0f s)', t_eval_start));
lgd2 = legend(ax2, 'Location', 'eastoutside');
style_dark_axes(ax2, lgd2, theme);

% 3. Sinyal kontrol torsi
ax3 = subplot(3, 1, 3); hold(ax3, 'on'); grid(ax3, 'on');
for s = 1:n_sc
    plot(ax3, res(s).t, res(s).tau(1, :), '-',  'Color', colors(s,:), 'LineWidth', 1.3, ...
        'DisplayName', [res(s).name ' tau Az']);
    plot(ax3, res(s).t, res(s).tau(2, :), '--', 'Color', colors(s,:), 'LineWidth', 1.1, ...
        'DisplayName', [res(s).name ' tau Alt']);
end
xlabel(ax3, 'Waktu (s)');
ylabel(ax3, 'Torsi (N\cdotm)');
title(ax3, 'Sinyal Kontrol Aktuator (Setelah Saturasi)');
lgd3 = legend(ax3, 'Location', 'eastoutside');
style_dark_axes(ax3, lgd3, theme);

%% Ekspor Animasi Video Dark Mode (Skenario 1 & 2 berdampingan)
export_video = true;
if export_video
    out_mp4 = fullfile(pwd, 'altazimuth_tracking_comparison.mp4');
    try
        vw = VideoWriter(out_mp4, 'MPEG-4');
        out_file = out_mp4;
    catch ME
        warning('MPEG-4 tidak tersedia (%s). Fallback ke Motion JPEG AVI.', ME.message);
        out_file = fullfile(pwd, 'altazimuth_tracking_comparison.avi');
        vw = VideoWriter(out_file, 'Motion JPEG AVI');
    end
    vw.FrameRate = 20;
    open(vw);

    n_anim = min(2, n_sc);
    f_anim = figure('Name', 'Animasi Pergerakan Teleskop', 'Color', theme.bg_fig, 'Position', [120, 120, 1040, 480]);

    [X, Y] = meshgrid(linspace(-1.1, 1.1, 2));
    Z_ground = zeros(size(X));

    for k = 1:max(1, round(1 / (vw.FrameRate * res(1).p.sim.dt))):numel(res(1).t)
        clf(f_anim);
        for s = 1:n_anim
            ax = subplot(1, n_anim, s); hold(ax, 'on'); grid(ax, 'on'); axis(ax, 'equal'); view(ax, 135, 25);

            k_s = min(k, numel(res(s).t));
            azA  = res(s).q_act(1, k_s);
            altA = res(s).q_act(2, k_s);
            azR  = res(s).q_ref(1, k_s);
            altR = res(s).q_ref(2, k_s);

            L  = 1.0;
            vA = L * [cos(altA)*sin(azA), cos(altA)*cos(azA), sin(altA)];
            vR = L * [cos(altR)*sin(azR), cos(altR)*cos(azR), sin(altR)];

            surf(ax, X, Y, Z_ground, ...
                'FaceColor', [0.16, 0.22, 0.30], ...
                'FaceAlpha', 0.35, ...
                'EdgeColor', theme.grid_col, ...
                'HandleVisibility', 'off');

            plot3(ax, [0 vA(1)], [0 vA(2)], [0 vA(3)], '-o', ...
                'Color', colors(s,:), 'MarkerFaceColor', colors(s,:), ...
                'LineWidth', 3.0, 'MarkerSize', 6.5, 'DisplayName', 'OTA Aktual');
            plot3(ax, [0 vR(1)], [0 vR(2)], [0 vR(3)], '--', ...
                'Color', [1.00, 0.36, 0.42], ...
                'LineWidth', 1.9, 'DisplayName', 'Target Ref');

            xlim(ax, [-1.1 1.1]); ylim(ax, [-1.1 1.1]); zlim(ax, [0 1.15]);
            xlabel(ax, 'E (m)'); ylabel(ax, 'N (m)'); zlabel(ax, 'Up');
            title(ax, sprintf('%s | t = %.1f s', strrep(res(s).name, '_', ' '), res(s).t(k_s)));
            lgd = legend(ax, 'Location', 'northeast');
            style_dark_axes(ax, lgd, theme);
        end
        drawnow;
        writeVideo(vw, getframe(f_anim));
    end

    close(vw);
    if isvalid(f_anim), close(f_anim); end
    fprintf('Video tersimpan: %s\n', out_file);
end

function style_dark_axes(ax, lgd, theme)
    set(ax, ...
        'Color', theme.bg_axes, ...
        'XColor', theme.fg_text, ...
        'YColor', theme.fg_text, ...
        'ZColor', theme.fg_text, ...
        'GridColor', theme.grid_col, ...
        'MinorGridColor', theme.grid_col, ...
        'GridAlpha', 0.45, ...
        'Box', 'on', ...
        'LineWidth', 1.0);
    if ~isempty(lgd) && isvalid(lgd)
        set(lgd, ...
            'Color', theme.bg_axes, ...
            'TextColor', theme.fg_text, ...
            'EdgeColor', theme.grid_col);
    end
end

function out = iff(cond, a, b)
    if cond, out = a; else, out = b; end
end
