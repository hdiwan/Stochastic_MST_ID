
function result = mst_certificate_K4(b, edges)
% MST_CERTIFICATE
% Returns true if partial assignment b is an MST certificate.
% Works for any undirected graph, not just K4.
%
% Process:
%   1. Contract spanning FOREST of 0-edges (acyclic 0-edges only)
%   2. Delete ALL 1-edges (every 1-edge deleted, no exceptions)
%   3. Check every remaining *-edge is a bridge or self-loop
%
% b     : 1xM int8 vector, entries 0/1/2  (2 = star)
% edges : Mx2 matrix of vertex pairs (vertices numbered from 1)

    n_edges = length(b);
    n_verts = max(edges(:));

    % ── Step 1: contract spanning forest of 0-edges ───────────────────────
    parent = 1:n_verts;
    for e = 1:n_edges
        if b(e) == 0
            u = edges(e,1); v = edges(e,2);
            ru = uf_find(parent, u);
            rv = uf_find(parent, v);
            if ru ~= rv
                parent = uf_union(parent, u, v);
            end
        end
    end

    repr = zeros(1, n_verts);
    for v = 1:n_verts
        repr(v) = uf_find(parent, v);
    end

    super_nodes = unique(repr);
    n_super     = length(super_nodes);
    node_map    = zeros(1, max(super_nodes));
    for i = 1:n_super
        node_map(super_nodes(i)) = i;
    end

    su_all = zeros(1, n_edges);
    sv_all = zeros(1, n_edges);
    for e = 1:n_edges
        su_all(e) = node_map(repr(edges(e,1)));
        sv_all(e) = node_map(repr(edges(e,2)));
    end

    % ── Step 2: delete ALL 1-edges ────────────────────────────────────────
    % Every 1-edge is deleted regardless of whether it is a bridge.
    % This may disconnect the graph — that is fine and expected.
    % We simply ignore 1-edges entirely in step 3.

    % ── Step 3: check every *-edge is a bridge or self-loop ───────────────
    star_u = [];
    star_v = [];
    for e = 1:n_edges
        if b(e) == 2
            star_u(end+1) = su_all(e); %#ok<AGROW>
            star_v(end+1) = sv_all(e); %#ok<AGROW>
        end
    end
    n_star = length(star_u);

    if n_star == 0
        result = true;
        return;
    end

    result = true;
    for se = 1:n_star
        su = star_u(se);
        sv = star_v(se);

        % Self-loop
        if su == sv
            continue;
        end

        % Bridge check through *-edges only
        keep = (1:n_star) ~= se;
        ou   = star_u(keep);
        ov   = star_v(keep);

        if ~bfs_connected(su, sv, ou, ov, n_super)
            continue;   % bridge => OK
        end

        result = false;
        return;
    end
end


function conn = bfs_connected(u, v, eu, ev, n_nodes)
    if u == v, conn = true; return; end
    visited = false(1, n_nodes);
    visited(u) = true;
    queue = u;
    conn = false;
    while ~isempty(queue)
        cur = queue(1); queue = queue(2:end);
        if cur == v, conn = true; return; end
        nbrs = [ev(eu == cur), eu(ev == cur)];
        for nb = nbrs
            if ~visited(nb)
                visited(nb) = true;
                queue(end+1) = nb; %#ok<AGROW>
            end
        end
    end
end

function r = uf_find(parent, x)
    while parent(x) ~= x, x = parent(x); end
    r = x;
end

function parent = uf_union(parent, u, v)
    ru = uf_find(parent, u);
    rv = uf_find(parent, v);
    if ru ~= rv, parent(rv) = ru; end
end