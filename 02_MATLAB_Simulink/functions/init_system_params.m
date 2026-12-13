function p = init_system_params()
p.T_sim = 1.2; p.f_res = 800; p.T_s = 1e-4; p.T_mppt = 1e-3;
p.I_sc_stc = 26.0; p.V_oc_stc = 580; p.V_mpp_stc = 500; p.I_mpp_stc = 24.0;
p.k_i_temp = 5e-4; p.k_v_temp = -3e-3; p.T_cell = 25;
p.D_init = 0.28; p.eps_mppt = 1e-4; p.dD_step = 2e-4; p.D_min = 0.05; p.D_max = 0.85;
p.C_pv_in = 1e-3; p.R_boost = 0.05; p.L_boost = 2e-3;
p.G_dc_bleed = 1e-4; p.C_dc = 3e-3; p.V_dc_ref = 700; p.P_pv_rated = 12000;
p.R_d = 1.0; p.R1 = 0.05; p.L1 = 2e-3; p.R2 = 0.05; p.L2 = 1.5e-3;
p.w_grid = 2*pi*50; p.V_ll_rms = 400; p.V_ph_rms = 400/sqrt(3); p.V_ph_peak = sqrt(2)*400/sqrt(3);
p.Ki_pll = 180; p.Kp_pll = 2.0; p.Ki_v = 2.0; p.Kp_v = 0.05; p.I_max = 40; p.Ki_i = 50; p.Kp_i = 5.0;
p.G_init = 1000; p.G_step_val = 600; p.fault_start = 0.50; p.fault_end = 1.10;
p.fault_class = 0; p.sag_factor = 0.8; p.ia_bias = 1.5; p.vdc_bias = 20;
end
