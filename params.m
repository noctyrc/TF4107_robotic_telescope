function p = params()

%% 1. Lokasi Observatorium & Waktu Sideris
p.site.lat_deg     = -6.9;              
p.site.lon_deg     = 107.6;             
p.site.phi         = deg2rad(p.site.lat_deg);
p.site.omega_sid   = 7.292115e-5;      
p.site.alt_min_deg = 15.0;             
p.site.alt_max_deg = 80.0;              

%% 2. Target Langit & Referensi Awal
p.target.ra_rad    = deg2rad(75.0);       
p.target.dec_rad   = deg2rad(-15.0);     
p.target.lst0_rad  = deg2rad(60.0);      
p.target.init_offset_rad = deg2rad([-12.0; -8.0]);

%% 3. Dinamika Fisik Sumbu [Az; Alt]
p.mech.J           = [4.5; 3.2];        
p.mech.b           = [1.8; 1.5];        

% Gesekan non-linear (Stribeck + Coulomb + Stiction)
p.fric.tau_c       = [0.25; 0.22];      
p.fric.tau_s       = [0.40; 0.35];      
p.fric.v_stribeck  = 0.002;             
p.fric.eps_sign    = 1e-4;              

%% 4. Aktuator & Saturasi
p.act.tau_max      = [12.0; 10.0];      

%% 5. Gangguan Angin (Disturbance)
p.wind.t_start     = 18.0;             
p.wind.t_end       = 28.0;             
p.wind.amp_sin     = [0.35; 0.25];     
p.wind.freq_rad_s  = [1.7; 1.3];        
p.wind.amp_noise   = [0.15; 0.10];     
p.wind.bg_noise    = [0.03; 0.02];     

%% 6. Representasi State-Space Linear per Sumbu (A, B, Bd, C)
% x_i = [theta_i; dtheta_i], u_i = tau_i, w_i = tau_fric + d_wind
p.ss = cell(2, 1);
for i = 1:2
    Ji = p.mech.J(i);
    bi = p.mech.b(i);
    A  = [0, 1; 0, -bi / Ji];
    B  = [0; 1 / Ji];
    Bd = [0; -1 / Ji];
    C  = [1, 0];
    p.ss{i} = struct('A', A, 'B', B, 'Bd', Bd, 'C', C);
end

%% 7. Parameter Kontroler (PID + Velocity Feedforward) & Bobot Optimalitas
p.ctrl.Kp          = [85.0; 75.0];
p.ctrl.Ki          = [40.0; 35.0];
p.ctrl.Kd          = [28.0; 24.0];
p.ctrl.Kff_v       = p.mech.b;        

% Bobot referensi untuk formulasi objektif tracking (Q_e, Q_d, R)
p.cost.Qe          = diag([100.0, 100.0]);
p.cost.Qd          = diag([10.0,  10.0]);
p.cost.R           = diag([0.01,  0.01]);

%% 8. Waktu Simulasi & Evaluasi
p.sim.dt           = 0.01;             
p.sim.t_end        = 40.0;           
p.sim.t_track_eval = 15.0;              
end
