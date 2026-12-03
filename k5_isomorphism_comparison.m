function k5_isomorphism_comparison()
% k5_isomorphism_comparison.m
% Compares four isomorphism definitions for K5 partial assignments:
%
% Definition 1 (strongest - current approach):
%   Two PAs equivalent if related by a vertex permutation of K5.
%   Uses all 120 automorphisms, canonical form = min permuted index.
%
% Definition 2 (minor isomorphism, drop self-loops):
%   Two PAs equivalent if their induced minors (contract 0s, delete 1s,
%   drop self-loops) are isomorphic as unlabeled multigraphs.
%   Uses MATLAB's isisomorphic.
%
% Definition 4 (minor isomorphism, keep self-loops):
%   Same as Definition 2, but self-loops created by contraction are
%   retained. This is the "standard" minor definition.
%
% Definition 3 (weighted graph isomorphism - weakest):
%   Two PAs equivalent if their partially-weighted K5 graphs
%   (edges labeled 0/1/star, self-loops kept) are isomorphic
%   as weighted graphs. Uses isisomorphic with EdgeVariables.
%
% For each definition: reports number of classes, solves the ILP,
% and reports Q value.

clc;

fprintf('=================================================================\n');
fprintf('  K5 Isomorphism Definition Comparison\n');
fprintf('=================================================================\n\n');

K5_edges = [1 2; 1 3; 1 4; 1 5; 2 3; 2 4; 2 5; 3 4; 3 5; 4 5];
n_edges = 10; n_verts = 5;
N_pa = 3^n_edges;  % 59049

% Build all partial assignments
fprintf('Building partial assignments...\n');
PA = zeros(N_pa, n_edges, 'int8');
for idx = 0:N_pa-1
    tmp = idx;
    for j = n_edges:-1:1; PA(idx+1,j)=mod(tmp,3); tmp=floor(tmp/3); end
end
pa2idx = @(b) sum(int32(b).*int32(3).^int32(n_edges-1:-1:0))+1;
all_star_idx = pa2idx(int8(2*ones(1,n_edges)));

% Certificates
fprintf('Computing certificates...\n');
is_cert = false(N_pa,1);
for idx=1:N_pa; is_cert(idx)=mst_certificate_K4(PA(idx,:),K5_edges); end
fprintf('Certificates: %d / %d\n\n', sum(is_cert), N_pa);

%% ── DEFINITION 1: Automorphism-based (current approach) ─────────────────
fprintf('=================================================================\n');
fprintf('Definition 1: Automorphism-based (current approach)\n');
fprintf('=================================================================\n');
tic;
assign1 = compute_auto_classes(PA, K5_edges, n_edges, n_verts);
t1 = toc;
reps1 = unique(assign1);
n_classes1 = length(reps1);
fprintf('Classes: %d (from %d PAs) in %.2f s\n', n_classes1, N_pa, t1);
Q1 = solve_reduced_ilp(PA, is_cert, assign1, n_classes1, reps1, ...
    all_star_idx, 'Def1');
fprintf('Q (Definition 1) = %d\n\n', Q1);

%% ── DEFINITION 2: Minor isomorphism (drop self-loops) ───────────────────
fprintf('=================================================================\n');
fprintf('Definition 2: Minor isomorphism (drop self-loops)\n');
fprintf('=================================================================\n');
tic;
assign2 = compute_minor_classes(PA, K5_edges, n_edges, n_verts);
t2 = toc;
reps2 = unique(assign2);
n_classes2 = length(reps2);
fprintf('Classes: %d (from %d PAs) in %.2f s\n', n_classes2, N_pa, t2);
Q2 = solve_reduced_ilp(PA, is_cert, assign2, n_classes2, reps2, ...
    all_star_idx, 'Def2');
fprintf('Q (Definition 2) = %d\n\n', Q2);

%% ── DEFINITION 4: Minor isomorphism (keep self-loops) ───────────────────
fprintf('=================================================================\n');
fprintf('Definition 4: Minor isomorphism (keep self-loops)\n');
fprintf('=================================================================\n');
tic;
assign4 = compute_minor_classes_with_loops(PA, K5_edges, n_edges, n_verts);
t4 = toc;
reps4 = unique(assign4);
n_classes4 = length(reps4);
fprintf('Classes: %d (from %d PAs) in %.2f s\n', n_classes4, N_pa, t4);
Q4 = solve_reduced_ilp(PA, is_cert, assign4, n_classes4, reps4, ...
    all_star_idx, 'Def4');
fprintf('Q (Definition 4) = %d\n\n', Q4);

%% ── DEFINITION 3: Weighted graph isomorphism (keep self-loops) ────
fprintf('=================================================================\n');
fprintf('Definition 3: Weighted graph isomorphism (Weakest)\n');
fprintf('=================================================================\n');
tic;
assign3 = compute_weighted_classes(PA, K5_edges, n_edges, n_verts);
t3 = toc;
reps3 = unique(assign3);
n_classes3 = length(reps3);
fprintf('Classes: %d (from %d PAs) in %.2f s\n', n_classes3, N_pa, t3);
Q3 = solve_reduced_ilp(PA, is_cert, assign3, n_classes3, reps3, ...
    all_star_idx, 'Def3');
fprintf('Q (Definition 3) = %d\n\n', Q3);

%% ── Summary ──────────────────────────────────────────────────────────────
fprintf('=================================================================\n');
fprintf('Summary\n');
fprintf('=================================================================\n');
fprintf('%-45s  %6s  %6s\n', 'Definition', 'Classes', 'Q');
fprintf('%s\n', repmat('-',1,60));
fprintf('%-45s  %6d  %6d\n', 'Def 1: Automorphism-based (current)', n_classes1, Q1);
fprintf('%-45s  %6d  %6d\n', 'Def 2: Minor isomorphism (drop self-loops)', n_classes2, Q2);
fprintf('%-45s  %6d  %6d\n', 'Def 4: Minor isomorphism (keep self-loops)', n_classes4, Q4);
fprintf('%-45s  %6d  %6d\n', 'Def 3: Weighted graph iso (weakest)', n_classes3, Q3);
if Q1==Q2 && Q2==Q3 && Q3==Q4
    fprintf('\nAll four definitions give the same Q value.\n');
    fprintf('Symmetry assumption appears consistent across definitions.\n');
else
    fprintf('\nDefinitions give DIFFERENT Q values -- symmetry assumption matters!\n');
    fprintf('Observed: Def1=%d, Def2=%d, Def4=%d, Def3=%d\n', Q1, Q2, Q4, Q3);

    if Q3 <= min([Q1 Q2 Q4])
        fprintf('Def3 (weighted graph iso) gave the smallest Q, as expected on\n');
        fprintf('a complete graph, where it reduces to plain vertex permutation.\n');
    else
        fprintf('NOTE: Def3 did NOT give the smallest Q this run -- worth\n');
        fprintf('investigating, since on a complete graph it should coincide\n');
        fprintf('exactly with Def1 (vertex permutation).\n');
    end
    if Q2 >= Q4
        fprintf('Def2 (drop self-loops, most aggressive merging) gave a Q >=\n');
        fprintf('Def4 (keep self-loops, less aggressive merging), consistent\n');
        fprintf('with more invalid merging producing a more inflated Q.\n');
    else
        fprintf('NOTE: Def2 gave a SMALLER Q than Def4 this run, which is the\n');
        fprintf('opposite of the usual pattern (more aggressive invalid merging\n');
        fprintf('should inflate Q at least as much, not less). Worth investigating.\n');
    end
end
end

%% ── Definition 1: Automorphism-based ────────────────────────────────────
function assign = compute_auto_classes(PA, K5_edges, n_edges, n_verts)
% Apply all 120 vertex permutations, canonical = min index

perms_v = perms(1:n_verts);
n_autos = size(perms_v,1);

% Build edge lookup
edge_lookup = zeros(n_verts);
for e=1:n_edges
    edge_lookup(K5_edges(e,1),K5_edges(e,2))=e;
    edge_lookup(K5_edges(e,2),K5_edges(e,1))=e;
end

% Precompute edge permutations
edge_perm = zeros(n_autos, n_edges, 'int32');
for a=1:n_autos
    pv=perms_v(a,:);
    for e=1:n_edges
        u=K5_edges(e,1); v=K5_edges(e,2);
        pu=pv(u); pv2=pv(v);
        edge_perm(a,e)=edge_lookup(min(pu,pv2),max(pu,pv2));
    end
end

N_pa = size(PA,1);
canonical = zeros(N_pa,1,'int32');
for idx=1:N_pa
    b=PA(idx,:);
    min_idx=int32(idx-1);
    for a=1:n_autos
        b_perm=b(edge_perm(a,:));
        perm_idx=int32(0);
        for j=1:n_edges; perm_idx=perm_idx*int32(3)+int32(b_perm(j)); end
        if perm_idx<min_idx, min_idx=perm_idx; end
    end
    canonical(idx)=min_idx+1;
end

reps=unique(canonical);
n_classes=length(reps);
rep_to_class=zeros(max(canonical),1,'int32');
for c=1:n_classes; rep_to_class(reps(c))=c; end
assign=zeros(N_pa,1,'int32');
for idx=1:N_pa; assign(idx)=rep_to_class(canonical(idx)); end
end

%% ── Definition 2: Minor isomorphism (drop self-loops) ───────────────────
function assign = compute_minor_classes(PA, K5_edges, n_edges, n_verts)
% Two PAs equivalent if their induced minors (contract 0s, delete 1s,
% drop self-loops) are isomorphic as unlabeled multigraphs.
% Use MATLAB's isisomorphic.

N_pa = size(PA,1);
assign = zeros(N_pa,1,'int32');
class_reps = {};  % store one graph per class
class_id = 1;

fprintf('  Computing minor classes (this may take a few minutes)...\n');
for idx=1:N_pa
    if mod(idx,5000)==0
        fprintf('  %d / %d...\n', idx, N_pa);
    end
    b = PA(idx,:);
    G = build_minor_graph(b, K5_edges, n_edges, n_verts, false);

    % Check against existing classes
    found = false;
    for c=1:length(class_reps)
        if isisomorphic(G, class_reps{c})
            assign(idx) = c;
            found = true;
            break;
        end
    end
    if ~found
        class_reps{end+1} = G;
        assign(idx) = class_id;
        class_id = class_id + 1;
    end
end
end

%% ── Definition 4: Minor isomorphism (KEEP self-loops) ────────────────────
function assign = compute_minor_classes_with_loops(PA, K5_edges, n_edges, n_verts)

N_pa = size(PA,1);
assign = zeros(N_pa,1,'int32');
class_reps = {};
class_id = 1;

fprintf('  Computing minor classes with self-loops kept...\n');
for idx=1:N_pa
    if mod(idx,5000)==0
        fprintf('  %d / %d...\n', idx, N_pa);
    end
    b = PA(idx,:);
    G = build_minor_graph(b, K5_edges, n_edges, n_verts, true);  % keep_self_loops = true

    found = false;
    for c=1:length(class_reps)
        if isisomorphic(G, class_reps{c})
            assign(idx) = c;
            found = true;
            break;
        end
    end
    if ~found
        class_reps{end+1} = G;
        assign(idx) = class_id;
        class_id = class_id + 1;
    end
end
end

%% ── Definition 3: Weighted graph isomorphism (keep self-loops) ───────────
function assign = compute_weighted_classes(PA, K5_edges, n_edges, n_verts)
% Two PAs equivalent if their partially-weighted K5 graphs
% (edges labeled 0/1/star=2, self-loops kept) are isomorphic
% as weighted graphs using isisomorphic with EdgeVariables.

N_pa = size(PA,1);
assign = zeros(N_pa,1,'int32');
class_reps = {};
class_id = 1;

fprintf('  Computing weighted graph classes...\n');
for idx=1:N_pa
    if mod(idx,5000)==0
        fprintf('  %d / %d...\n', idx, N_pa);
    end
    b = PA(idx,:);
    G = build_weighted_graph(b, K5_edges, n_edges, n_verts);

    found = false;
    for c=1:length(class_reps)
        if isisomorphic(G, class_reps{c}, 'EdgeVariables', {'Weight'})
            assign(idx) = c;
            found = true;
            break;
        end
    end
    if ~found
        class_reps{end+1} = G;
        assign(idx) = class_id;
        class_id = class_id + 1;
    end
end
end

%% ── Build minor graph (Definitions 2 and 4) ───────────────────────────────
function G = build_minor_graph(b, edges, n_edges, n_verts, keep_self_loops)
% Contract 0-edges, delete 1-edges, optionally keep self-loops
parent = 1:n_verts;
for e=1:n_edges
    if b(e)==0
        u=edges(e,1); v=edges(e,2);
        ru=parent(u); while parent(ru)~=ru, ru=parent(ru); end
        rv=parent(v); while parent(rv)~=rv, rv=parent(rv); end
        if ru~=rv, parent(rv)=ru; end
    end
end
for v=1:n_verts; r=v; while parent(r)~=r, r=parent(r); end; parent(v)=r; end

% Build star-edge list
src=[]; dst=[];
for e=1:n_edges
    if b(e)==2  % star = unknown
        u=parent(edges(e,1)); v=parent(edges(e,2));
        if u~=v || keep_self_loops
            src(end+1)=u; dst(end+1)=v;
        end
    end
end

if isempty(src)
    G = graph();
else
    G = graph(src, dst);
end
end

%% ── Build weighted graph (Definition 3) ──────────────────────────────────
function G = build_weighted_graph(b, edges, n_edges, n_verts)
% Build K5 with edge weights = b values (0, 1, or 2=star)
% Include ALL edges (including self-loops from contraction)
% This represents the partial assignment as a weighted graph on K5

% We represent this as a graph on n_verts vertices with all edges
% labeled by their partial assignment value
src = zeros(1,n_edges);
dst = zeros(1,n_edges);
wts = zeros(1,n_edges);
for e=1:n_edges
    src(e) = edges(e,1);
    dst(e) = edges(e,2);
    wts(e) = double(b(e));  % 0, 1, or 2 (star)
end
G = graph(src, dst, wts);
% Store weights as edge variable
G.Edges.Weight = wts';
end

%% ── Solve reduced ILP ────────────────────────────────────────────────────
function Q_val = solve_reduced_ilp(PA, is_cert, assign, n_classes, reps, ...
    all_star_idx, label)

fprintf('  Building reduced ILP (%d classes)...\n', n_classes);

N_vars = n_classes + 1; Q_idx = n_classes + 1;
all_star_class = assign(all_star_idx);

class_is_cert = false(n_classes,1);
for idx=1:length(assign)
    if is_cert(idx), class_is_cert(assign(idx))=true; end
end
fprintf('  Certificate classes: %d / %d\n', sum(class_is_cert), n_classes);

rows={}; rhs=[];
r=zeros(1,N_vars); r(all_star_class)=1; rows{end+1}=r; rhs(end+1)=0;
r=zeros(1,N_vars); r(all_star_class)=-1; rows{end+1}=r; rhs(end+1)=0;
for c=find(class_is_cert)'
    r=zeros(1,N_vars); r(c)=1; r(Q_idx)=-1; rows{end+1}=r; rhs(end+1)=0;
    r=zeros(1,N_vars); r(c)=-1; r(Q_idx)=1; rows{end+1}=r; rhs(end+1)=0;
end
n_eq=length(rhs);
for c=find(~class_is_cert)'
    if c==all_star_class, continue; end
    r=zeros(1,N_vars); r(c)=1; r(Q_idx)=-1; rows{end+1}=r; rhs(end+1)=-1;
end

% Monotonicity
mono_pairs=containers.Map('KeyType','int64','ValueType','logical');
N_pa=size(PA,1); n_edges=size(PA,2);
for idx=1:N_pa
    b=PA(idx,:); cb=assign(idx);
    for s=find(b==2)
        for val=[0 1]
            b2=b; b2(s)=val;
            idx2=0; for j=1:n_edges; idx2=idx2*3+int32(b2(j)); end; idx2=idx2+1;
            cb2=assign(idx2);
            if cb==cb2, continue; end
            key=int64(cb)*(n_classes+1)+int64(cb2);
            if ~isKey(mono_pairs,key)
                mono_pairs(key)=true;
                r=zeros(1,N_vars); r(cb)=1; r(cb2)=-1;
                rows{end+1}=r; rhs(end+1)=0;
            end
        end
    end
end

% Submodularity
sub_quads=containers.Map('KeyType','int64','ValueType','logical');
for idx=1:N_pa
    b=PA(idx,:); stars=find(b==2);
    if length(stars)<2, continue; end
    cb=assign(idx);
    for si=1:length(stars)-1
        for sj=si+1:length(stars)
            pi=stars(si); pj=stars(sj);
            for vi=[0 1]
                bb=b; bb(pi)=vi;
                ib=0; for j=1:n_edges; ib=ib*3+int32(bb(j)); end; ib=ib+1;
                cbb=assign(ib);
                for vj=[0 1]
                    ba=b; ba(pj)=vj;
                    ia=0; for j=1:n_edges; ia=ia*3+int32(ba(j)); end; ia=ia+1;
                    cba=assign(ia);
                    bp=b; bp(pi)=vi; bp(pj)=vj;
                    ibp=0; for j=1:n_edges; ibp=ibp*3+int32(bp(j)); end; ibp=ibp+1;
                    cbp=assign(ibp);
                    key=int64(cbp)*(n_classes+1)^3+int64(cba)*(n_classes+1)^2+...
                        int64(cb)*(n_classes+1)+int64(cbb);
                    if ~isKey(sub_quads,key)
                        sub_quads(key)=true;
                        r=zeros(1,N_vars);
                        r(cbp)=r(cbp)+1; r(cba)=r(cba)-1;
                        r(cb)=r(cb)+1;   r(cbb)=r(cbb)-1;
                        if any(r~=0), rows{end+1}=r; rhs(end+1)=0; end
                    end
                end
            end
        end
    end
end

fprintf('  Constraints: %d\n', length(rhs));

A=sparse(vertcat(rows{:})); b_rhs=rhs(:);
f=zeros(N_vars,1); f(Q_idx)=1;
lb=zeros(N_vars,1); lb(Q_idx)=1;
ub=1e4*ones(N_vars,1);
model.A=A; model.rhs=b_rhs;
model.sense=[repmat('=',1,n_eq) repmat('<',1,size(A,1)-n_eq)]';
model.obj=f; model.lb=lb; model.ub=ub;

% LP
model.vtype=repmat('C',N_vars,1);
params.OutputFlag=0; params.TimeLimit=120;
res_lp=gurobi(model,params);
fprintf('  LP Q: %.4f\n', res_lp.objval);

% ILP
model.vtype=repmat('I',N_vars,1);
params.OutputFlag=0; params.TimeLimit=3600;
tic; res_ilp=gurobi(model,params); t=toc;
fprintf('  ILP status: %s (%.2f s)\n', res_ilp.status, t);
if strcmp(res_ilp.status,'OPTIMAL')||strcmp(res_ilp.status,'SUBOPTIMAL')
    Q_val=round(res_ilp.objval);
else
    Q_val=NaN;
end
end