function sc = scenarios()

% Skenario 1: Nominal (slew moderat + angin latar kecil)
sc(1).name = 'S1_Nominal_Tracking';
sc(1).desc = 'Offset awal moderat (-12/-8 deg), gain PID dasar, gangguan angin latar';
sc(1).init_offset_deg = [-12.0; -8.0];
sc(1).kp_scale = [1.0; 1.0];
sc(1).ki_scale = [1.0; 1.0];
sc(1).kd_scale = [1.0; 1.0];
sc(1).wind_amp_sin = [0.35; 0.25];
sc(1).wind_amp_noise = [0.15; 0.10];
sc(1).wind_active = true;

% Skenario 2: Slew besar + hembusan angin kuat + gain lebih agresif
sc(2).name = 'S2_LargeSlew_StrongWind';
sc(2).desc = 'Offset awal besar (-28/+16 deg), hembusan angin lebih kuat, Kp/Kd ditingkatkan';
sc(2).init_offset_deg = [-28.0; 16.0];
sc(2).kp_scale = [1.25; 1.25];
sc(2).ki_scale = [1.20; 1.20];
sc(2).kd_scale = [1.15; 1.15];
sc(2).wind_amp_sin = [1.10; 0.85];
sc(2).wind_amp_noise = [0.45; 0.35];
sc(2).wind_active = true;

% Skenario 3: Gain underdamped / tanpa angin besar
sc(3).name = 'S3_LowDamping_Calm';
sc(3).desc = 'Kd diturunkan untuk menguji osilasi/overshoot saat slew';
sc(3).init_offset_deg = [-18.0; -10.0];
sc(3).kp_scale = [1.10; 1.10];
sc(3).ki_scale = [0.80; 0.80];
sc(3).kd_scale = [0.45; 0.45];
sc(3).wind_amp_sin = [0.05; 0.05];
sc(3).wind_amp_noise = [0.02; 0.02];
sc(3).wind_active = true;
end
