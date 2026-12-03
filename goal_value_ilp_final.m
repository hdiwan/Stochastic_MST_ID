%% goal_value_ilp_final.m
% Computes submodular goal value Q via the ILP from Section 9 of:
%   Bach et al. (2018) "Submodular goal value of Boolean functions"
%   Discrete Applied Mathematics.
%
% PHASE 0 — MST certificate sanity checks on small graphs
% PHASE 1 — Boolean verification tests (7 tests)
% PHASE 2 — MST on K4
% PHASE 3 — Graph modifications: parallel edges and subdivisions

clc; clear; close all;

fprintf('=================================================================\n');
fprintf('  Submodular Goal Value ILP — Bach et al. 2018\n');
fprintf('=================================================================\n\n');

% ── PROBLEM SWITCH ────────────────────────────────────────────────────────
% 'structure' : find WHICH edges are in the MST (current problem)
% 'weight'    : find the total WEIGHT of the MST (stricter certificates)
%
% Change PROBLEM below to switch between the two formulations.
% Phases 2-3 use cert_fn and follow this switch; Phases 0 and 4 are
% fixed structural checks (see their own notes) and always test
% mst_certificate_K4 regardless of this setting.
PROBLEM = 'structure';  % <-- change to 'weight' to switch

if strcmp(PROBLEM, 'weight')
    cert_fn = @(b, edges) mst_certificate_weight(b, edges);
    fprintf('Problem: MST WEIGHT (find total weight of MST)\n');
else
    cert_fn = @(b, edges) mst_certificate_K4(b, edges);
    fprintf('Problem: MST STRUCTURE (find which edges are in MST)\n');
end
fprintf('\n');

%% ── PHASE 0: MST certificate sanity checks ───────────────────────────────

fprintf('─────────────────────────────────────────────────────────────────\n');
fprintf('PHASE 0 — MST certificate sanity checks on small graphs\n');
fprintf('─────────────────────────────────────────────────────────────────\n\n');

tri   = [1 2; 1 3; 2 3];
path4 = [1 2; 2 3; 3 4];

% NOTE: Phase 0 always validates mst_certificate_K4 (the structural
% certificate) directly via @mst_certificate_K4, regardless of the
% PROBLEM switch above. These expected values encode structural-MST
% facts (e.g. "a bridge *-edge is fine") that do NOT hold under
% mst_certificate_weight, where bridge *-edges are never certificates
% (their weight is unknown). This phase is a fixed sanity check of the
% base algorithm, not a demonstration of whichever cert_fn is selected.
mst_check(int8([0 0 2]), tri,   @mst_certificate_K4, true,  'Triangle: [0 0 *] — two zeros span, * becomes self-loop');
mst_check(int8([1 2 2]), tri,   @mst_certificate_K4, true,  'Triangle: [1 * *] — 1-edge deleted, remaining two * are both bridges');
mst_check(int8([2 2 2]), tri,   @mst_certificate_K4, false, 'Triangle: [* * *] — all unknown, not a certificate');
mst_check(int8([0 2 2]), tri,   @mst_certificate_K4, false, 'Triangle: [0 * *] — one zero, two * on cycle, not a certificate');
mst_check(int8([1 1 2]), tri,   @mst_certificate_K4, true,  'Triangle: [1 1 *] — both 1-edges deleted, * is a bridge');
mst_check(int8([0 0 0]), tri,   @mst_certificate_K4, true,  'Triangle: [0 0 0] — all zeros, fully assigned');
mst_check(int8([1 1 1]), tri,   @mst_certificate_K4, true,  'Triangle: [1 1 1] — all ones, fully assigned');
mst_check(int8([2 2 2]), path4, @mst_certificate_K4, true,  'Path4:    [* * *] — path has no cycles, all * are bridges');
mst_check(int8([0 2 2]), path4, @mst_certificate_K4, true,  'Path4:    [0 * *] — contract 1-2, remaining * edges still bridges');
mst_check(int8([1 2 2]), path4, @mst_certificate_K4, true,  'Path4:    [1 * *] — 1-edge deleted, * edges are bridges');
fprintf('\n');

%% ── PHASE 1: Boolean verification tests ─────────────────────────────────

fprintf('─────────────────────────────────────────────────────────────────\n');
fprintf('PHASE 1 — Boolean verification tests\n');
fprintf('─────────────────────────────────────────────────────────────────\n\n');

fprintf('Test 1: OR on n=3  (expected Q = 3)\n');
run_ilp(3, @(b) cert_or(b), 3, 'OR-3');

fprintf('Test 2: 2-of-4  (expected Q = 6)\n');
run_ilp(4, @(b) cert_kofn(b,2), 6, '2-of-4');

fprintf('Test 3: read-once DNF (x1^x2)v(x3^x4)  (expected Q = 8)\n');
run_ilp(4, @(b) cert_readonce_4(b), 8, 'DNF-(2)(2)');

fprintf('Test 4: 3-of-6  (expected Q = 12)\n');
run_ilp(6, @(b) cert_kofn(b,3), 12, '3-of-6');

fprintf('Test 5: 2-of-5  (expected Q = 8)\n');
run_ilp(5, @(b) cert_kofn(b,2), 8, '2-of-5');

fprintf('Test 6: read-once DNF (x1^x2)v(x3^x4)v(x5^x6)  (expected Q = 24)\n');
run_ilp(6, @(b) cert_readonce_222(b), 24, 'DNF-(2)(2)(2)');

fprintf('Test 7: read-once DNF (x1^x2)v(x3^x4^x5)  (expected Q = 12)\n');
run_ilp(5, @(b) cert_readonce_23(b), 12, 'DNF-(2)(3)');

%% ── PHASE 2: MST on K4 ───────────────────────────────────────────────────

fprintf('─────────────────────────────────────────────────────────────────\n');
fprintf('PHASE 2 — MST certificate condition on K4\n');
fprintf('─────────────────────────────────────────────────────────────────\n\n');

K4_edges = [1 2; 1 3; 1 4; 2 3; 2 4; 3 4];
run_ilp(6, @(b) cert_fn(b, K4_edges), NaN, 'MST on K4');

%% ── PHASE 3: Graph modifications ────────────────────────────────────────

fprintf('─────────────────────────────────────────────────────────────────\n');
fprintf('PHASE 3 — Graph modifications: parallel edges and subdivisions\n');
fprintf('─────────────────────────────────────────────────────────────────\n\n');

fprintf('Square + 2 parallel pairs: [1-2,1-2,2-3,3-4,3-4,1-4]  (6 edges)\n');
sq_par_edges = [1 2; 1 2; 2 3; 3 4; 3 4; 1 4];
run_ilp(6, @(b) cert_fn(b, sq_par_edges), NaN, 'Square+2parallel');

fprintf('Square + diagonal: [1-2,2-3,3-4,4-1,1-3]  (5 edges)\n');
sq_diag_edges = [1 2; 2 3; 3 4; 1 4; 1 3];
run_ilp(5, @(b) cert_fn(b, sq_diag_edges), NaN, 'Square+diagonal');

fprintf('Square + diagonal + 1 parallel: [1-2,1-2,2-3,3-4,4-1,1-3]  (6 edges)\n');
sq_diag_par_edges = [1 2; 1 2; 2 3; 3 4; 1 4; 1 3];
run_ilp(6, @(b) cert_fn(b, sq_diag_par_edges), NaN, 'Square+diagonal+1par');

fprintf('Fan graph F2 = K3 (triangle, 3 vertices, 3 edges)\n');
% expected_Q=2 is verified by the (n-1)*(m-(n-1)) formula for the
% STRUCTURAL certificate only (2*1=2, matches Phase 3b's live table).
% No independently-verified expected value exists for the weight
% certificate, so we don't assert one there.
if strcmp(PROBLEM, 'structure')
    k3_expected = 2;
else
    k3_expected = NaN;
end
run_ilp(3, @(b) cert_fn(b, tri), k3_expected, 'Fan-F2=K3');

fprintf('Fan graph F3 (path 1-2-3 + hub 4, 4 vertices, 5 edges)\n');
F3_edges = [1 2; 2 3; 1 4; 2 4; 3 4];
run_ilp(5, @(b) cert_fn(b, F3_edges), NaN, 'Fan-F3');

fprintf('Fan graph F4 (path 1-2-3-4 + hub 5, 5 vertices, 7 edges)\n');
F4_edges = [1 2; 2 3; 3 4; 1 5; 2 5; 3 5; 4 5];
run_ilp(7, @(b) cert_fn(b, F4_edges), NaN, 'Fan-F4');

fprintf('Dual of Fan F4 (4 vertices, 7 edges)\n');
F4_dual_edges = [1 2; 1 3; 1 4; 1 2; 1 4; 2 3; 3 4];
run_ilp(7, @(b) cert_fn(b, F4_dual_edges), NaN, 'Dual-Fan-F4');

% ── Simple SP graphs (no parallel edges) ─────────────────────────────────
% Cycles: simplest bridgeless simple SP graphs
% Formula for C_n: (n-1)*(n-(n-1)) = (n-1)*1 = n-1
fprintf('Cycle C5 (5 vertices, 5 edges)\n');
C5_edges = [1 2; 2 3; 3 4; 4 5; 5 1];
run_ilp(5, @(b) cert_fn(b, C5_edges), NaN, 'C5');

fprintf('Cycle C6 (6 vertices, 6 edges)\n');
C6_edges = [1 2; 2 3; 3 4; 4 5; 5 6; 6 1];
run_ilp(6, @(b) cert_fn(b, C6_edges), NaN, 'C6');

% Theta(3,2,2): three internally disjoint paths between vertices 1 and 6
%   path of length 3: 1-2-3-6
%   path of length 2: 1-4-6
%   path of length 2: 1-5-6
% 6 vertices, 7 edges, simple (no parallel edges), bridgeless SP
fprintf('Theta(3,2,2) (6 vertices, 7 edges)\n');
Theta322_edges = [1 2; 2 3; 3 6; 1 4; 4 6; 1 5; 5 6];
run_ilp(7, @(b) cert_fn(b, Theta322_edges), NaN, 'Theta(3,2,2)');
% Built by alternating series (AND) and parallel (OR) compositions:
%   x4 OR x5  → parallel edges v1-v2
%   AND x3    → series edge v2-v3
%   OR x2     → parallel edge v1-v3 (spans both)
%   AND x1    → series edge v3-v4
% Result: 4 vertices, 5 edges
fprintf('Alternating AND/OR tree (4 vertices, 5 edges)\n');
alt_tree_edges = [1 2; 1 2; 2 3; 1 3; 3 4];
run_ilp(5, @(b) cert_fn(b, alt_tree_edges), NaN, 'Alt-AND/OR-tree');

% ── Graphs with no edges in series or parallel ────────────────────────────
fprintf('Complete bipartite K_2,3 (5 vertices, 6 edges)\n');
K23_edges = [1 3; 1 4; 1 5; 2 3; 2 4; 2 5];
run_ilp(6, @(b) cert_fn(b, K23_edges), NaN, 'K2,3');

% Adjust LARGE_GRAPH_TIMEOUT_SECONDS to give them more time.
LARGE_GRAPH_TIMEOUT_SECONDS = 600;  % <-- CHANGE THIS to increase timeout

% Wheel graph W4: 4-cycle + hub (8 edges, 5 vertices, 6561 PAs)
% W3 = K4 already computed above (Q=9)
fprintf('Wheel graph W4 (4-cycle + hub, 5 vertices, 8 edges)\n');
W4_edges = [1 2; 2 3; 3 4; 4 1; 1 5; 2 5; 3 5; 4 5];
run_ilp_timed(8, @(b) cert_fn(b, W4_edges), NaN, 'W4', LARGE_GRAPH_TIMEOUT_SECONDS);

% Fan graph F5: too large (9 edges, 19683 PAs) — crashes MATLAB, commented out
% F5_edges = [1 2; 2 3; 3 4; 4 5; 1 6; 2 6; 3 6; 4 6; 5 6];
% run_ilp_timed(9, @(b) mst_certificate_K4(b, F5_edges), NaN, 'Fan-F5', LARGE_GRAPH_TIMEOUT_SECONDS);

%   1 ==== 2
%   |      |
%   4 ---- 3
fprintf('Square + 1 parallel edge: [1-2,1-2,2-3,3-4,1-4]  (5 edges)\n');
sq_par1_edges = [1 2; 1 2; 2 3; 3 4; 1 4];
run_ilp(5, @(b) cert_fn(b, sq_par1_edges), NaN, 'Square+1parallel');

% K4 subdivide edge 1-2: replace with 1-5-2 (7 edges, 5 vertices, 2187 PAs)
fprintf('K4 subdivide edge 1-2 (insert vertex 5, 5 vertices, 7 edges)\n');
K4_sub1_edges = [1 5; 5 2; 1 3; 1 4; 2 3; 2 4; 3 4];
run_ilp(7, @(b) cert_fn(b, K4_sub1_edges), NaN, 'K4 subdivide(1-2)');

% Plain path: 3 vertices, 2 edges (1-2, 2-3)
fprintf('Plain path P3: [1-2, 2-3]  (2 edges)\n');
path3_edges = [1 2; 2 3];
run_ilp(2, @(b) cert_fn(b, path3_edges), NaN, 'Path-P3');

% Path + self-loop on v2: same path with extra self-loop (3 edges)
fprintf('Path P3 + self-loop on v2: [1-2, 2-3, 2-2]  (3 edges)\n');
path3_loop_edges = [1 2; 2 3; 2 2];
run_ilp(3, @(b) cert_fn(b, path3_loop_edges), NaN, 'Path-P3+loop');

fprintf('=================================================================\n');
fprintf('PHASE 3b — Formula check: Q vs (n-1)*(m-(n-1))\n');
fprintf('(rank * corank of graphic matroid)\n');
fprintf('Q_struct and Q_weight below are computed LIVE by solving the ILP\n');
fprintf('with mst_certificate_K4 and mst_certificate_weight respectively.\n');
fprintf('=================================================================\n\n');

formula_graphs = {
    '── Fan family ──────────────────', 0, zeros(1,2);
    'Fan-F2 = K3',                3, [1 2; 1 3; 2 3];
    'Fan-F3',                     4, [1 2; 2 3; 1 4; 2 4; 3 4];
    'Fan-F4',                     5, [1 2; 2 3; 3 4; 1 5; 2 5; 3 5; 4 5];
    '── Wheel family ────────────────', 0, zeros(1,2);
    'Wheel-W3 = K4',              4, [1 2; 1 3; 1 4; 2 3; 2 4; 3 4];
    'Wheel-W4',                   5, [1 2; 2 3; 3 4; 4 1; 1 5; 2 5; 3 5; 4 5];
    '── Simple SP (no parallel edges) ──', 0, zeros(1,2);
    'C5 (cycle)',                  5, [1 2; 2 3; 3 4; 4 5; 5 1];
    'C6 (cycle)',                  6, [1 2; 2 3; 3 4; 4 5; 5 6; 6 1];
    'Theta(3,2,2)',                6, [1 2; 2 3; 3 6; 1 4; 4 6; 1 5; 5 6];
    '── New graphs ──────────────────', 0, zeros(1,2);
    'Alt-AND/OR-tree',            4, [1 2; 1 2; 2 3; 1 3; 3 4];
    'K2,3 (no series/parallel)',  5, [1 3; 1 4; 1 5; 2 3; 2 4; 2 5];
    '── Other graphs ────────────────', 0, zeros(1,2);
    'Dual-Fan-F4',                4, [1 2; 1 3; 1 4; 1 2; 1 4; 2 3; 3 4];
    'Square+diagonal',            4, [1 2; 2 3; 3 4; 1 4; 1 3];
    'Square+diagonal+1par',       4, [1 2; 1 2; 2 3; 3 4; 1 4; 1 3];
    'Square+1parallel',           4, [1 2; 1 2; 2 3; 3 4; 1 4];
    'Square+2parallel',           4, [1 2; 1 2; 2 3; 3 4; 3 4; 1 4];
    'K4 subdivide(1-2)',          5, [1 5; 5 2; 1 3; 1 4; 2 3; 2 4; 3 4];
};

LARGE_EDGE_THRESHOLD = 8;
SMALL_GRAPH_TIMEOUT_SECONDS = 300;

fprintf('%-28s  %3s  %3s  %6s  %9s  %9s  %6s\n',...
    'Graph','n','m','formula','Q_struct','Q_weight','diff');
fprintf('%s\n',repmat('-',1,80));
inverted_graphs = {};
for fi=1:size(formula_graphs,1)
    glabel   = formula_graphs{fi,1};
    n_verts  = formula_graphs{fi,2};
    edges_fi = formula_graphs{fi,3};
    if n_verts == 0
        fprintf('\n%s\n', glabel);
        continue;
    end
    m_edges     = size(edges_fi,1);
    formula_val = (n_verts-1)*(m_edges-(n_verts-1));

    if m_edges >= LARGE_EDGE_THRESHOLD
        row_timeout = LARGE_GRAPH_TIMEOUT_SECONDS;
    else
        row_timeout = SMALL_GRAPH_TIMEOUT_SECONDS;
    end

    [Q_struct, struct_exact, struct_lb] = solve_Q_value(m_edges, ...
        @(b) mst_certificate_K4(b, edges_fi), row_timeout);
    [Q_weight, weight_exact, weight_lb] = solve_Q_value(m_edges, ...
        @(b) mst_certificate_weight(b, edges_fi), row_timeout);

    qs_str = fmt_Q(Q_struct, struct_exact, struct_lb);
    qw_str = fmt_Q(Q_weight, weight_exact, weight_lb);
    if isnan(Q_struct)||isnan(Q_weight), diff_str='';
    else, diff_str=sprintf('%+d',Q_weight-Q_struct); end
    fprintf('%-28s  %3d  %3d  %6d  %9s  %9s  %6s\n',...
        glabel, n_verts, m_edges, formula_val, qs_str, qw_str, diff_str);

    if ~isnan(Q_struct) && ~isnan(Q_weight) && Q_weight < Q_struct
        inverted_graphs{end+1} = glabel; %#ok<AGROW>
    end
end
if isempty(inverted_graphs)
    fprintf('\nNote: no graph above showed Q_weight < Q_struct.\n\n');
else
    fprintf('\nNote: Q_weight < Q_struct for: %s\n\n', strjoin(inverted_graphs, ', '));
end

fprintf('=================================================================\n');
fprintf('PHASE 4 — Useless query constraint comparison\n');
fprintf('(Does adding bridge/self-loop constraints change Q?)\n');
fprintf('=================================================================\n\n');

small_graphs = {
    'Triangle',               [1 2; 1 3; 2 3];
    'Triangle+parallel(1-2)', [1 2; 1 2; 1 3; 2 3];
    'Triangle+2par(1-2)',     [1 2; 1 2; 1 2; 1 3; 2 3];
    'Square',                 [1 2; 2 3; 3 4; 1 4];
    'Square+diagonal',        [1 2; 2 3; 3 4; 1 4; 1 3];
    'Square+parallel(1-2)',   [1 2; 1 2; 2 3; 3 4; 1 4];
    'K4',                     [1 2; 1 3; 1 4; 2 3; 2 4; 3 4];
};

fprintf('%-32s  %6s  %6s  %s\n', 'Graph', 'Q_base', 'Q_use', 'Result');
fprintf('%s\n', repmat('-',1,62));

for gi = 1:size(small_graphs,1)
    glabel = small_graphs{gi,1};
    gedges = small_graphs{gi,2};
    gn     = size(gedges,1);
    [gQ1, gQ2] = run_useless_comparison(gedges, gn, @mst_certificate_K4);
    if isnan(gQ1)||isnan(gQ2)
        gstatus = 'SOLVER FAILED';
    elseif gQ1==gQ2
        gstatus = 'unchanged';
    else
        gstatus = sprintf('CHANGED %d->%d', gQ1, gQ2);
    end
    fprintf('%-32s  %6d  %6d  %s\n', glabel, gQ1, gQ2, gstatus);
end
fprintf('\n');

fprintf('=================================================================\n');
fprintf('  Done.\n');
fprintf('=================================================================\n');


%% =========================================================================
%  CORE ILP
% =========================================================================
function run_ilp(n, cert_fn, expected_Q, label)

    N_pa = 3^n;

    % Enumerate all partial assignments
    PA = zeros(N_pa, n, 'int8');
    for idx = 0:N_pa-1
        tmp = idx;
        for j = n:-1:1
            PA(idx+1,j) = mod(tmp,3);
            tmp = floor(tmp/3);
        end
    end

    % All-star index
    all_star_idx = 0;
    for j = 1:n, all_star_idx = all_star_idx*3 + 2; end
    all_star_idx = all_star_idx + 1;

    % Identify certificates
    is_cert = false(N_pa,1);
    for idx = 1:N_pa
        is_cert(idx) = cert_fn(PA(idx,:));
    end

    fprintf('   Partial assignments : %d\n', N_pa);
    fprintf('   Certificates        : %d\n', sum(is_cert));
    fprintf('   Non-certificates    : %d\n', sum(~is_cert));

    % Variables: x = [g(b_1)...g(b_{N_pa}); Q]
    N_vars = N_pa + 1;
    Q_idx  = N_pa + 1;

    f_obj        = zeros(N_vars,1);
    f_obj(Q_idx) = 1;

    lb        = zeros(N_vars,1);
    lb(Q_idx) = 1;
    ub        = 1e4 * ones(N_vars,1);

    % Build constraints as cell array of rows
    rows = {}; rhs = [];

    % (1) g(all-star) = 0
    r = zeros(1,N_vars); r(all_star_idx) =  1; rows{end+1}=r; rhs(end+1)= 0;
    r = zeros(1,N_vars); r(all_star_idx) = -1; rows{end+1}=r; rhs(end+1)= 0;

    % (2) g(cert) = Q via two inequalities
    for idx = find(is_cert)'
        r = zeros(1,N_vars); r(idx)= 1; r(Q_idx)=-1; rows{end+1}=r; rhs(end+1)= 0;
        r = zeros(1,N_vars); r(idx)=-1; r(Q_idx)= 1; rows{end+1}=r; rhs(end+1)= 0;
    end

    % (3) g(non-cert) <= Q-1
    for idx = find(~is_cert)'
        if idx == all_star_idx, continue; end
        r = zeros(1,N_vars); r(idx)=1; r(Q_idx)=-1;
        rows{end+1}=r; rhs(end+1)=-1;
    end

    % (4) Monotonicity
    for idx = 1:N_pa
        b = PA(idx,:);
        for s = find(b==2)
            for val = [0 1]
                b2 = b; b2(s) = val;
                idx2 = pa2idx(b2,n);
                r = zeros(1,N_vars); r(idx)=1; r(idx2)=-1;
                rows{end+1}=r; rhs(end+1)=0;
            end
        end
    end

    % (5) Submodularity
    for idx = 1:N_pa
        b     = PA(idx,:);
        stars = find(b==2);
        if length(stars) < 2, continue; end
        for si = 1:length(stars)-1
            for sj = si+1:length(stars)
                pi = stars(si); pj = stars(sj);
                for vi = [0 1]
                    bb = b; bb(pi)=vi; ib = pa2idx(bb,n);
                    for vj = [0 1]
                        ba = b; ba(pj)=vj; ia = pa2idx(ba,n);
                        bp = b; bp(pi)=vi; bp(pj)=vj; ibp = pa2idx(bp,n);
                        r = zeros(1,N_vars);
                        r(ibp)=1; r(ia)=-1; r(idx)=1; r(ib)=-1;
                        rows{end+1}=r; rhs(end+1)=0;
                    end
                end
            end
        end
    end

    fprintf('   Building constraints...\n');
    A     = sparse(vertcat(rows{:}));
    b_rhs = rhs(:);
    fprintf('   Inequality constraints : %d\n', size(A,1));

    % Build Gurobi model
    n_eq = 2 + 2*sum(is_cert);  % all-star (2) + cert equalities
    gmodel.A     = A;
    gmodel.rhs   = b_rhs;
    gmodel.sense = [repmat('=',1,n_eq) repmat('<',1,size(A,1)-n_eq)]';
    gmodel.obj   = f_obj;
    gmodel.lb    = lb;
    gmodel.ub    = ub;

    % LP relaxation
    gmodel.vtype = repmat('C', N_vars, 1);
    gparams.OutputFlag = 0;
    gparams.TimeLimit  = 120;
    result_lp = gurobi(gmodel, gparams);

    if ~strcmp(result_lp.status,'OPTIMAL')
        fprintf('   LP relaxation : INFEASIBLE (%s)\n\n', result_lp.status);
        return;
    end
    fprintf('   LP relaxation : FEASIBLE  (Q_LP = %.4f)\n', result_lp.objval);

    % ILP
    fprintf('   Solving ILP...\n');
    gmodel.vtype = repmat('I', N_vars, 1);
    gparams.TimeLimit = 600;

    tic;
    result_ilp = gurobi(gmodel, gparams);
    elapsed = toc;

    fprintf('\n   ── Results: %s ──\n', label);
    fprintf('   Status       : %s\n', result_ilp.status);
    fprintf('   Time         : %.2f s\n', elapsed);

    if strcmp(result_ilp.status,'OPTIMAL') || strcmp(result_ilp.status,'SUBOPTIMAL')
        Q_val  = round(result_ilp.objval);
        g_vals = result_ilp.x(1:N_pa);

        fprintf('   Goal value Q : %d\n', Q_val);

        if ~isnan(expected_Q)
            if Q_val == expected_Q
                fprintf('   Verification : PASS  (expected %d)\n', expected_Q);
            else
                fprintf('   Verification : FAIL  (expected %d, got %d)\n', expected_Q, Q_val);
            end
        else
            fprintf('   M^2 = %d^2 = %d\n', n, n^2);
            if Q_val > n^2
                fprintf('   Conjecture   : Q > M^2 => polynomial goal value RULED OUT\n');
            else
                fprintf('   Conjecture   : Q <= M^2 => polynomial goal value still possible\n');
            end
        end

        fprintf('\n   Utility function summary:\n');
        fprintf('   g range       : [%d, %d]\n', min(round(g_vals)), max(round(g_vals)));
        fprintf('   Distinct vals : %d\n',        numel(unique(round(g_vals))));
        fprintf('   g(all-star)   : %d\n',        round(g_vals(all_star_idx)));
        fprintf('   g(certs)      : min=%d, max=%d\n', ...
            min(round(g_vals(is_cert))), max(round(g_vals(is_cert))));
        fprintf('   g(non-certs)  : min=%d, max=%d\n', ...
            min(round(g_vals(~is_cert))), max(round(g_vals(~is_cert))));

        % Verify monotonicity
        mono_ok = true;
        for idx = 1:N_pa
            b = PA(idx,:);
            for s = find(b==2)
                for val = [0 1]
                    b2=b; b2(s)=val; idx2=pa2idx(b2,n);
                    if round(g_vals(idx2)) < round(g_vals(idx))
                        mono_ok = false;
                    end
                end
            end
        end

        % Verify submodularity
        sub_ok = true;
        for idx = 1:N_pa
            b=PA(idx,:); stars=find(b==2);
            if length(stars)<2, continue; end
            for si=1:length(stars)-1
                for sj=si+1:length(stars)
                    pi=stars(si); pj=stars(sj);
                    for vi=[0 1]
                        bb=b; bb(pi)=vi; ib=pa2idx(bb,n);
                        for vj=[0 1]
                            ba=b; ba(pj)=vj; ia=pa2idx(ba,n);
                            bp=b; bp(pi)=vi; bp(pj)=vj; ibp=pa2idx(bp,n);
                            if round(g_vals(ibp))-round(g_vals(ia)) ...
                                    +round(g_vals(idx))-round(g_vals(ib)) > 0
                                sub_ok = false;
                            end
                        end
                    end
                end
            end
        end

        fprintf('   Monotonicity  : %s\n', tf(mono_ok));
        fprintf('   Submodularity : %s\n', tf(sub_ok));
    else
        fprintf('   Solver did not find a solution (%s).\n', result_ilp.status);
    end
    fprintf('\n');
end


%% =========================================================================
%  CERTIFICATE FUNCTIONS
% =========================================================================

function r = cert_or(b)
    if any(b==1),               r=true;  return; end
    if all(b~=2) && all(b==0),  r=true;  return; end
    r = false;
end

function r = cert_kofn(b, k)
    if sum(b==1) >= k,             r=true; return; end
    if sum(b==1)+sum(b==2) < k,    r=true; return; end
    r = false;
end

function r = cert_readonce_4(b)
    if b(1)==1 && b(2)==1,                        r=true; return; end
    if b(3)==1 && b(4)==1,                        r=true; return; end
    if (b(1)==0||b(2)==0) && (b(3)==0||b(4)==0), r=true; return; end
    r = false;
end

function r = cert_readonce_222(b)
    if b(1)==1 && b(2)==1, r=true; return; end
    if b(3)==1 && b(4)==1, r=true; return; end
    if b(5)==1 && b(6)==1, r=true; return; end
    t1 = (b(1)==0||b(2)==0);
    t2 = (b(3)==0||b(4)==0);
    t3 = (b(5)==0||b(6)==0);
    if t1&&t2&&t3, r=true; return; end
    r = false;
end

function r = cert_readonce_23(b)
    if b(1)==1 && b(2)==1,             r=true; return; end
    if b(3)==1 && b(4)==1 && b(5)==1,  r=true; return; end
    t1 = (b(1)==0||b(2)==0);
    t2 = (b(3)==0||b(4)==0||b(5)==0);
    if t1&&t2, r=true; return; end
    r = false;
end

function mst_check(b, edges, cert_fn, expected, description)
    result = cert_fn(b, edges);
    if result == expected
        fprintf('   PASS : %s\n', description);
    else
        fprintf('   FAIL : %s\n', description);
    end
end


%% =========================================================================
%  INDEX HELPER
% =========================================================================
function idx = pa2idx(b, n)
    idx = 0;
    for j = 1:n, idx = idx*3 + int32(b(j)); end
    idx = idx + 1;
end

%% =========================================================================
%  QUIET GOAL-VALUE SOLVER (used by Phase 3b to populate the formula table)
% =========================================================================
function [Q_val, is_exact, lp_bound] = solve_Q_value(n, cert_fn, timeout_secs)
% Q_val    : NaN if no integer solution was found within timeout_secs;
%            otherwise the solver's best objective value.
% is_exact : true only if Gurobi proved optimality before the timeout.
%            false means Q_val is a valid upper bound, not a proven value.
% lp_bound : ceil(LP relaxation objective) — a valid lower bound on Q,
%            returned even when no integer incumbent was found at all
%            (Q_val = NaN), so that case is not a total information loss.

    N_pa = 3^n;
    PA = zeros(N_pa, n, 'int8');
    for idx = 0:N_pa-1
        tmp = idx;
        for j = n:-1:1
            PA(idx+1,j) = mod(tmp,3);
            tmp = floor(tmp/3);
        end
    end
    all_star_idx = pa2idx(2*ones(1,n,'int8'), n);

    is_cert = false(N_pa,1);
    for idx = 1:N_pa
        is_cert(idx) = cert_fn(PA(idx,:));
    end

    N_vars = N_pa + 1; Q_idx = N_pa + 1;
    f_obj = zeros(N_vars,1); f_obj(Q_idx) = 1;
    lb = zeros(N_vars,1); lb(Q_idx) = 1;
    ub = 1e4*ones(N_vars,1);

    rows = {}; rhs = [];
    r=zeros(1,N_vars); r(all_star_idx)= 1; rows{end+1}=r; rhs(end+1)= 0;
    r=zeros(1,N_vars); r(all_star_idx)=-1; rows{end+1}=r; rhs(end+1)= 0;
    for idx=find(is_cert)'
        r=zeros(1,N_vars); r(idx)= 1; r(Q_idx)=-1; rows{end+1}=r; rhs(end+1)= 0;
        r=zeros(1,N_vars); r(idx)=-1; r(Q_idx)= 1; rows{end+1}=r; rhs(end+1)= 0;
    end
    for idx=find(~is_cert)'
        if idx==all_star_idx, continue; end
        r=zeros(1,N_vars); r(idx)=1; r(Q_idx)=-1; rows{end+1}=r; rhs(end+1)=-1;
    end
    for idx=1:N_pa
        b=PA(idx,:);
        for s=find(b==2)
            for val=[0 1]
                b2=b; b2(s)=val; idx2=pa2idx(b2,n);
                r=zeros(1,N_vars); r(idx)=1; r(idx2)=-1;
                rows{end+1}=r; rhs(end+1)=0;
            end
        end
    end
    for idx=1:N_pa
        b=PA(idx,:); stars=find(b==2);
        if length(stars)<2, continue; end
        for si=1:length(stars)-1
            for sj=si+1:length(stars)
                pi=stars(si); pj=stars(sj);
                for vi=[0 1]
                    bb=b; bb(pi)=vi; ib=pa2idx(bb,n);
                    for vj=[0 1]
                        ba=b; ba(pj)=vj; ia=pa2idx(ba,n);
                        bp=b; bp(pi)=vi; bp(pj)=vj; ibp=pa2idx(bp,n);
                        r=zeros(1,N_vars);
                        r(ibp)=1; r(ia)=-1; r(idx)=1; r(ib)=-1;
                        rows{end+1}=r; rhs(end+1)=0;
                    end
                end
            end
        end
    end

    A = sparse(vertcat(rows{:})); b_rhs = rhs(:);
    n_eq = 2 + 2*sum(is_cert);
    gmodel.A = A; gmodel.rhs = b_rhs;
    gmodel.sense = [repmat('=',1,n_eq) repmat('<',1,size(A,1)-n_eq)]';
    gmodel.obj = f_obj; gmodel.lb = lb; gmodel.ub = ub;

    % LP relaxation first, to get a lower bound even if the ILP times
    % out with no integer incumbent at all.
    gmodel.vtype = repmat('C', N_vars, 1);
    gp_lp.OutputFlag = 0; gp_lp.TimeLimit = 120;
    result_lp = gurobi(gmodel, gp_lp);
    if strcmp(result_lp.status, 'OPTIMAL')
        lp_bound = ceil(result_lp.objval);
    else
        lp_bound = NaN;
    end

    gmodel.vtype = repmat('I', N_vars, 1);

    gparams.OutputFlag = 0;
    gparams.TimeLimit  = timeout_secs;
    result = gurobi(gmodel, gparams);
    if isfield(result, 'objbound')
        % objbound comes from actual B&B search and is at least as tight
        % as the plain LP relaxation bound computed above.
        lp_bound = max(lp_bound, ceil(result.objbound));
    end

    if strcmp(result.status, 'OPTIMAL')
        Q_val = round(result.objval);
        is_exact = true;
    elseif isfield(result, 'objval')
        candidate = round(result.objval);

        if ~isnan(lp_bound) && candidate > 10 * max(lp_bound, 1)
            Q_val = NaN;
            is_exact = false;
        else
            Q_val = candidate;  
            is_exact = false;
        end
    else
        Q_val = NaN;
        is_exact = false;
    end
end

function s = fmt_Q(Q_val, is_exact, lp_bound)
    if nargin < 3, lp_bound = NaN; end
    if isnan(Q_val)
        if isnan(lp_bound)
            s = 'N/A';
        else
            s = sprintf('>=%d', lp_bound);
        end
    elseif is_exact
        s = sprintf('%d', Q_val);
    else
        s = sprintf('%d*', Q_val);
    end
end

function s = tf(b)
    if b, s='PASS'; else, s='FAIL'; end
end

%% =========================================================================
%  RUN ILP WITH TIMEOUT
%  Same as run_ilp but accepts a timeout parameter for Gurobi.
% =========================================================================
function run_ilp_timed(n, cert_fn, expected_Q, label, timeout_secs)
    N_pa = 3^n;
    fprintf('   Partial assignments : %d\n', N_pa);
    fprintf('   Timeout             : %d s\n', timeout_secs);

    PA = zeros(N_pa, n, 'int8');
    for idx = 0:N_pa-1
        tmp = idx;
        for j = n:-1:1; PA(idx+1,j)=mod(tmp,3); tmp=floor(tmp/3); end
    end
    all_star_idx = pa2idx(2*ones(1,n,'int8'), n);

    is_cert = false(N_pa,1);
    for idx=1:N_pa; is_cert(idx)=cert_fn(PA(idx,:)); end
    fprintf('   Certificates        : %d\n', sum(is_cert));

    N_vars=N_pa+1; Q_idx=N_pa+1;
    f_obj=zeros(N_vars,1); f_obj(Q_idx)=1;
    lb=zeros(N_vars,1); lb(Q_idx)=1;
    ub=1e4*ones(N_vars,1);
    rows={}; rhs=[];

    r=zeros(1,N_vars); r(all_star_idx)= 1; rows{end+1}=r; rhs(end+1)= 0;
    r=zeros(1,N_vars); r(all_star_idx)=-1; rows{end+1}=r; rhs(end+1)= 0;
    for idx=find(is_cert)'
        r=zeros(1,N_vars); r(idx)= 1; r(Q_idx)=-1; rows{end+1}=r; rhs(end+1)= 0;
        r=zeros(1,N_vars); r(idx)=-1; r(Q_idx)= 1; rows{end+1}=r; rhs(end+1)= 0;
    end
    for idx=find(~is_cert)'
        if idx==all_star_idx, continue; end
        r=zeros(1,N_vars); r(idx)=1; r(Q_idx)=-1; rows{end+1}=r; rhs(end+1)=-1;
    end
    for idx=1:N_pa
        b=PA(idx,:);
        for s=find(b==2)
            for val=[0 1]
                b2=b; b2(s)=val; idx2=pa2idx(b2,n);
                r=zeros(1,N_vars); r(idx)=1; r(idx2)=-1;
                rows{end+1}=r; rhs(end+1)=0;
            end
        end
    end
    for idx=1:N_pa
        b=PA(idx,:); stars=find(b==2);
        if length(stars)<2, continue; end
        for si=1:length(stars)-1
            for sj=si+1:length(stars)
                pi=stars(si); pj=stars(sj);
                for vi=[0 1]
                    bb=b; bb(pi)=vi; ib=pa2idx(bb,n);
                    for vj=[0 1]
                        ba=b; ba(pj)=vj; ia=pa2idx(ba,n);
                        bp=b; bp(pi)=vi; bp(pj)=vj; ibp=pa2idx(bp,n);
                        r=zeros(1,N_vars); r(ibp)=1; r(ia)=-1; r(idx)=1; r(ib)=-1;
                        rows{end+1}=r; rhs(end+1)=0;
                    end
                end
            end
        end
    end

    fprintf('   Building constraints...\n');
    A=sparse(vertcat(rows{:})); b_rhs=rhs(:);
    fprintf('   Constraints : %d\n', size(A,1));

    n_eq=2+2*sum(is_cert);
    gmodel.A=A; gmodel.rhs=b_rhs;
    gmodel.sense=[repmat('=',1,n_eq) repmat('<',1,size(A,1)-n_eq)]';
    gmodel.obj=f_obj; gmodel.lb=lb; gmodel.ub=ub;

    % LP relaxation
    gmodel.vtype=repmat('C',N_vars,1);
    gparams.OutputFlag=0; gparams.TimeLimit=120;
    result_lp=gurobi(gmodel,gparams);
    if ~strcmp(result_lp.status,'OPTIMAL')
        fprintf('   LP : %s\n\n', result_lp.status); return;
    end
    fprintf('   LP relaxation : Q_LP = %.4f\n', result_lp.objval);

    % ILP with timeout
    gmodel.vtype=repmat('I',N_vars,1);
    gparams.TimeLimit=timeout_secs;  % <-- controlled by LARGE_GRAPH_TIMEOUT_SECONDS

    fprintf('   Solving ILP (timeout=%ds)...\n', timeout_secs);
    tic;
    result_ilp=gurobi(gmodel,gparams);
    elapsed=toc;

    lb_val = ceil(result_lp.objval);
    if isfield(result_ilp, 'objbound')
        lb_val = max(lb_val, ceil(result_ilp.objbound));
    end

    fprintf('\n   ── Results: %s ──\n', label);
    fprintf('   Status  : %s\n', result_ilp.status);
    fprintf('   Time    : %.2f s\n', elapsed);

    if strcmp(result_ilp.status,'OPTIMAL')
        Q_val=round(result_ilp.objval);
        fprintf('   Q       : %d  (EXACT)\n', Q_val);
        if ~isnan(expected_Q)
            if Q_val==expected_Q, fprintf('   Verify  : PASS\n');
            else, fprintf('   Verify  : FAIL (expected %d)\n', expected_Q); end
        end
    elseif strcmp(result_ilp.status,'SUBOPTIMAL') || isfield(result_ilp,'objval')
        Q_val=round(result_ilp.objval);
        if Q_val > 10 * max(lb_val, 1)
            fprintf('   No trustworthy integer solution found within timeout.\n');
            fprintf('   (best incumbent found, %d, was far above the LP/B&B lower\n', Q_val);
            fprintf('    bound of %d and is discarded as unreliable)\n', lb_val);
            fprintf('   LP lower bound: Q >= %d\n', lb_val);
        else
            fprintf('   Q       : %d  (UPPER BOUND — timed out)\n', Q_val);
            fprintf('   Q lower : %d  (from LP/B&B)\n', lb_val);
            fprintf('   Range   : [%d, %d]\n', lb_val, Q_val);
        end
    else
        fprintf('   No integer solution found within timeout.\n');
        fprintf('   LP lower bound: Q >= %d\n', lb_val);
    end
    fprintf('\n');
end


%% =========================================================================
%  USELESS CONSTRAINT COMPARISON
%  Runs Phase 1 (standard ILP) and Phase 2 (with useless constraints)
%  for a given graph and returns both Q values.
% =========================================================================
function [Q1, Q2] = run_useless_comparison(edges, n, cert_fn)
    N_pa = 3^n;
    PA   = zeros(N_pa, n, 'int8');
    for idx = 0:N_pa-1
        tmp = idx;
        for j = n:-1:1; PA(idx+1,j)=mod(tmp,3); tmp=floor(tmp/3); end
    end
    all_star_idx = pa2idx(2*ones(1,n,'int8'), n);

    is_cert = false(N_pa,1);
    for idx=1:N_pa; is_cert(idx)=cert_fn(PA(idx,:),edges); end

    % Build base constraints
    N_vars=N_pa+1; Q_idx=N_pa+1;
    rows={}; rhs=[];
    r=zeros(1,N_vars); r(all_star_idx)= 1; rows{end+1}=r; rhs(end+1)= 0;
    r=zeros(1,N_vars); r(all_star_idx)=-1; rows{end+1}=r; rhs(end+1)= 0;
    for idx=find(is_cert)'
        r=zeros(1,N_vars); r(idx)= 1; r(Q_idx)=-1; rows{end+1}=r; rhs(end+1)= 0;
        r=zeros(1,N_vars); r(idx)=-1; r(Q_idx)= 1; rows{end+1}=r; rhs(end+1)= 0;
    end
    for idx=find(~is_cert)'
        if idx==all_star_idx, continue; end
        r=zeros(1,N_vars); r(idx)=1; r(Q_idx)=-1; rows{end+1}=r; rhs(end+1)=-1;
    end
    for idx=1:N_pa
        b=PA(idx,:);
        for s=find(b==2)
            for val=[0 1]
                b2=b; b2(s)=val; idx2=pa2idx(b2,n);
                r=zeros(1,N_vars); r(idx)=1; r(idx2)=-1;
                rows{end+1}=r; rhs(end+1)=0;
            end
        end
    end
    for idx=1:N_pa
        b=PA(idx,:); stars=find(b==2);
        if length(stars)<2, continue; end
        for si=1:length(stars)-1
            for sj=si+1:length(stars)
                pi=stars(si); pj=stars(sj);
                for vi=[0 1]
                    bb=b; bb(pi)=vi; ib=pa2idx(bb,n);
                    for vj=[0 1]
                        ba=b; ba(pj)=vj; ia=pa2idx(ba,n);
                        bp=b; bp(pi)=vi; bp(pj)=vj; ibp=pa2idx(bp,n);
                        r=zeros(1,N_vars); r(ibp)=1; r(ia)=-1; r(idx)=1; r(ib)=-1;
                        rows{end+1}=r; rhs(end+1)=0;
                    end
                end
            end
        end
    end
    A_base=sparse(vertcat(rows{:})); b_base=rhs(:);

    % Solve Phase 1 with Gurobi
    f=zeros(N_vars,1); f(Q_idx)=1;
    lb=zeros(N_vars,1); lb(Q_idx)=1;
    ub=1e4*ones(N_vars,1);
    n_eq1=2+2*sum(is_cert);
    gm1.A=A_base; gm1.rhs=b_base;
    gm1.sense=[repmat('=',1,n_eq1) repmat('<',1,size(A_base,1)-n_eq1)]';
    gm1.obj=f; gm1.lb=lb; gm1.ub=ub;
    gm1.vtype=repmat('I',N_vars,1);
    gp.OutputFlag=0; gp.TimeLimit=300;
    r1=gurobi(gm1,gp);
    if ~strcmp(r1.status,'OPTIMAL')&&~strcmp(r1.status,'SUBOPTIMAL'); Q1=NaN; Q2=NaN; return; end
    Q1=round(r1.objval);
    g1=round(r1.x(1:N_pa));

    % Build useless constraints
    u_rows={}; u_rhs=[];
    for idx=1:N_pa
        if is_cert(idx), continue; end
        b=PA(idx,:);
        for e=find(b==2)
            if ~is_useless_local(b,e,edges,n), continue; end
            b0=b;b0(e)=0;i0=pa2idx(b0,n);
            b1=b;b1(e)=1;i1=pa2idx(b1,n);
            r=zeros(1,N_vars); r(idx)=1; r(i0)=-1; u_rows{end+1}=r; u_rhs(end+1)=0; %#ok<AGROW>
            r=zeros(1,N_vars); r(i0)=1; r(idx)=-1; u_rows{end+1}=r; u_rhs(end+1)=0; %#ok<AGROW>
            r=zeros(1,N_vars); r(idx)=1; r(i1)=-1; u_rows{end+1}=r; u_rhs(end+1)=0; %#ok<AGROW>
            r=zeros(1,N_vars); r(i1)=1; r(idx)=-1; u_rows{end+1}=r; u_rhs(end+1)=0; %#ok<AGROW>
        end
    end

    % Check if Phase 1 already satisfies useless constraints
    if ~isempty(u_rows)
        Au=sparse(vertcat(u_rows{:}));
        if max(Au*double([g1;Q1])-u_rhs(:)) <= 1e-6
            Q2=Q1; return;
        end
    end

    % Solve Phase 2 with Gurobi
    A2=[A_base; sparse(vertcat(u_rows{:}))];
    b2=[b_base; u_rhs(:)];
    n_eq2=2+2*sum(is_cert);
    gm2.A=A2; gm2.rhs=b2;
    gm2.sense=[repmat('=',1,n_eq2) repmat('<',1,size(A2,1)-n_eq2)]';
    gm2.obj=f; gm2.lb=lb; gm2.ub=ub;
    gm2.vtype=repmat('I',N_vars,1);
    r2=gurobi(gm2,gp);
    if ~strcmp(r2.status,'OPTIMAL')&&~strcmp(r2.status,'SUBOPTIMAL'); Q2=NaN; return; end
    Q2=round(r2.objval);
end

function result=is_useless_local(b,e,edges,n_edges)
    n_verts=max(edges(:)); parent=1:n_verts;
    for e2=1:n_edges
        if b(e2)==0
            u=edges(e2,1);v=edges(e2,2);
            ru=uf_find_local(parent,u); rv=uf_find_local(parent,v);
            if ru~=rv, parent=uf_union_local(parent,u,v); end
        end
    end
    repr=zeros(1,n_verts);
    for v=1:n_verts, repr(v)=uf_find_local(parent,v); end
    sn=unique(repr); nsn=length(sn);
    nm=zeros(1,max(sn)); for i=1:nsn, nm(sn(i))=i; end
    su=nm(repr(edges(e,1))); sv=nm(repr(edges(e,2)));
    if su==sv, result=true; return; end
    ou=[]; ov=[];
    for e2=1:n_edges
        if e2==e||b(e2)~=2, continue; end
        ou(end+1)=nm(repr(edges(e2,1))); %#ok<AGROW>
        ov(end+1)=nm(repr(edges(e2,2))); %#ok<AGROW>
    end
    vis=false(1,nsn); vis(su)=true; q=su; conn=false;
    while ~isempty(q)
        c=q(1); q=q(2:end);
        if c==sv, conn=true; break; end
        nb=[ov(ou==c),ou(ov==c)];
        for x=nb, if ~vis(x), vis(x)=true; q(end+1)=x; end, end
    end
    result=~conn;
end

function r=uf_find_local(p,x), while p(x)~=x, x=p(x); end; r=x; end
function p=uf_union_local(p,u,v)
    ru=uf_find_local(p,u); rv=uf_find_local(p,v);
    if ru~=rv, p(rv)=ru; end
end
