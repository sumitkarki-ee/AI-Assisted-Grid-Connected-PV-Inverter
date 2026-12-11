function params = init_system_params()
% INIT_SYSTEM_PARAMS Computes and returns verified electrical and control
% parameters for the 12 kWp Three-Phase Grid-Connected PV Inverter (Model A).
% Compatible with MATLAB R2024b (v24.2).

    %% 1. Simulation & Control Timing
    params.f_sw        = 10e3;              % Switching frequency [Hz]
    params.T_s         = 1 / params.f_sw;   % Control sample time [100 us]
    params.T_mppt      = 1e-3;              % MPPT sample time [1 ms]
    params.T_sim       = 1.5;               % Default simulation duration [s]

    %% 2. Grid Specifications (400 V L-L RMS, 50 Hz)
    params.V_ll_rms    = 400.0;                             % Line-to-line RMS voltage [V]
    params.V_ph_rms    = params.V_ll_rms / sqrt(3);         % Phase RMS voltage [230.94 V]
    params.V_ph_peak   = params.V_ph_rms * sqrt(2);         % Phase peak voltage [326.60 V]
    params.f_grid      = 50.0;                              % Nominal grid frequency [Hz]
    params.w_grid      = 2 * pi * params.f_grid;            % Nominal angular frequency [rad/s]
    params.R_grid      = 0.05;                              % Grid equivalent resistance [Ohm]
    params.L_grid      = 0.2e-3;                            % Grid equivalent inductance [H]

    %% 3. PV Array Specifications (12 kWp at STC: 1000 W/m^2, 25 degC)
    % Scaled 14 series x 3 parallel strings (42 modules x 285.7 W)
    params.P_pv_rated  = 12000.0;           % Rated MPP power [W]
    params.V_oc_stc    = 605.0;             % Open-circuit voltage at STC [V]
    params.V_mpp_stc   = 500.0;             % MPP voltage at STC [V]
    params.I_sc_stc    = 25.8;              % Short-circuit current at STC [A]
    params.I_mpp_stc   = 24.0;              % MPP current at STC [A]
    params.k_i_temp    = 0.0005;            % Current temp coefficient [1/degC]
    params.k_v_temp    = -0.0031;           % Voltage temp coefficient [1/degC]
    params.R_s_pv      = 0.45;              % Array equivalent series resistance [Ohm]
    params.C_pv_in     = 220e-6;            % PV input decoupling capacitor [F]

    %% 4. DC-DC Boost Converter & DC-Link
    params.L_boost     = 6.0e-3;            % Boost inductance [H]
    params.R_boost     = 0.05;              % Boost inductor ESR [Ohm]
    params.D_init      = 0.2857;            % Initial duty cycle (1 - 500/700)
    params.D_min       = 0.05;              % Minimum duty cycle limit
    params.D_max       = 0.75;              % Maximum duty cycle limit
    params.V_dc_ref    = 700.0;             % Nominal DC-link voltage reference [V]
    params.C_dc        = 2000e-6;           % DC-link capacitance [F]
    params.G_dc_bleed  = 1 / 50e3;          % Bleeder conductance [S]

    %% 5. LCL Output Filter
    params.L1          = 1.5e-3;            % Inverter-side inductance [H]
    params.R1          = 0.10;              % Inverter-side inductor ESR [Ohm]
    params.L2          = 0.75e-3;           % Grid-side inductance [H]
    params.R2          = 0.05;              % Grid-side inductor ESR [Ohm]
    params.C_f         = 10e-6;             % Filter capacitance [F]
    params.R_d         = 2.4;               % Passive damping resistor [Ohm]

    % Resonance frequency check
    L_eq               = (params.L1 * params.L2) / (params.L1 + params.L2);
    params.f_res       = 1 / (2 * pi * sqrt(L_eq * params.C_f));

    %% 6. Closed-Loop Controller Gains (Power-Invariant dq Frame)
    % In power-invariant Park transform, V_d_nom = sqrt(3) * V_ph_rms = 400 V
    V_d_nom            = sqrt(3) * params.V_ph_rms;

    % A. SRF-PLL (zeta = 0.707, wn = 110 rad/s)
    wn_pll             = 110.0;
    zeta_pll           = 0.707;
    params.Kp_pll      = (2 * zeta_pll * wn_pll) / V_d_nom;
    params.Ki_pll      = (wn_pll^2) / V_d_nom;

    % B. Inner dq Current Controller (bandwidth = 500 Hz)
    L_tot              = params.L1 + params.L2;
    R_tot              = params.R1 + params.R2;
    w_cc               = 2 * pi * 500.0;
    params.Kp_i        = L_tot * w_cc;
    params.Ki_i        = R_tot * w_cc;
    params.I_max       = 35.0;              % Peak dq current limit [A]

    % C. Outer DC-Link Voltage Controller (bandwidth = 25 Hz, zeta = 0.707)
    % Negative sign: positive Id exports active power and discharges C_dc
    w_cv               = 2 * pi * 25.0;
    zeta_v             = 0.707;
    params.Kp_v        = -2 * zeta_v * w_cv * params.C_dc;
    params.Ki_v        = -(w_cv^2) * params.C_dc;

    % D. Incremental Conductance MPPT Step
    params.dD_step     = 2e-4;              % Duty-cycle perturbation per MPPT step
    params.eps_mppt    = 1e-3;              % Zero-division guard threshold

    %% 7. Default Scenario / Fault Configuration (Class 0: Normal)
    params.G_init      = 1000.0;            % Initial irradiance [W/m^2]
    params.G_step_val  = 1000.0;            % Post-step irradiance [W/m^2]
    params.G_step_time = 0.6;               % Irradiance change time [s]
    params.T_cell      = 25.0;              % Cell temperature [degC]

    params.fault_class = 0;                 % 0:Normal, 1:Sag, 2:IaBias, 3:VdcBias, 4:Irrad
    params.fault_start = 0.8;               % Fault activation time [s]
    params.fault_end   = 1.2;               % Fault deactivation time [s]
    params.sag_factor  = 0.70;              % Remaining voltage pu during Class 1 sag
    params.ia_bias     = 4.0;               % Current sensor DC offset [A] (Class 2)
    params.vdc_bias    = 35.0;              % DC voltage sensor offset [V] (Class 3)
end