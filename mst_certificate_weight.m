function result = mst_certificate_weight(b, edges)
% MST_CERTIFICATE_WEIGHT
% Returns true if partial assignment b is a certificate for the
% WEIGHTED MST problem — knowing the total WEIGHT of the MST,
% not just its structure.
%
% Stricter than mst_certificate_K4:
%   *-edges that are bridges → NOT OK (forced into MST but weight unknown)
%   *-edges that are self-loops → still OK (not in MST, weight irrelevant)
%
% All other logic identical to mst_certificate_K4.
%
% b     : 1xM int8 vector, entries 0/1/2  (2 = star), one per edge
% edges : Mx2 matrix of vertex pairs (vertices numbered from 1)

    n_edges = length(b);
    n_verts = max(edges(:));   % works for any graph, not just K4

    % ── Step 1: contract SPANNING FOREST of 0-edges ───────────────────────
    % Only contract 0-edges that don't form a cycle with already-contracted
    % 0-edges. Use union-find: only merge if endpoints in different components.
    parent = 1:n_verts;
    for e = 1:n_edges
        if b(e) == 0
            u = edges(e,1); v = edges(e,2);
            ru = uf_find(parent, u);
            rv = uf_find(parent, v);
            if ru ~= rv
                % acyclic 0-edge: contract it
                parent = uf_union(parent, u, v);
            end
            % if ru==rv: this 0-edge forms a cycle with other 0-edges
            % => redundant, skip (don't contract)
        end
    end

    % Map every vertex to its super-node representative
    repr = zeros(1, n_verts);
    for v = 1:n_verts
        repr(v) = uf_find(parent, v);
    end

    % Compact super-node indices 1..n_super
    super_nodes = unique(repr);
    n_super     = length(super_nodes);
    node_map    = zeros(1, n_verts);
    for i = 1:n_super
        node_map(super_nodes(i)) = i;
    end

    % Remap all edges to super-node indices
    su_all = zeros(1, n_edges);
    sv_all = zeros(1, n_edges);
    for e = 1:n_edges
        su_all(e) = node_map(repr(edges(e,1)));
        sv_all(e) = node_map(repr(edges(e,2)));
    end

    % ── Step 2: delete non-bridge 1-edges ────────────────────────────────
    % A 1-edge is a non-bridge if its removal leaves its two endpoints
    % still connected through the remaining graph (other 1-edges + *-edges).
    % Delete it. Keep only bridge 1-edges.
    %
    % We do this iteratively: keep deleting non-bridge 1-edges until
    % all remaining 1-edges are bridges.
    is_deleted = false(1, n_edges);  % tracks deleted 1-edges

    changed = true;
    while changed
        changed = false;
        for e = 1:n_edges
            if b(e) ~= 1, continue; end       % only process 1-edges
            if is_deleted(e), continue; end    % already deleted

            % Check if edge e is a bridge:
            % Remove it temporarily, check connectivity of su_all(e) and sv_all(e)
            % through remaining 1-edges (not deleted) and *-edges
            su = su_all(e); sv = sv_all(e);

            % Self-loop after contraction: delete it (irrelevant)
            if su == sv
                is_deleted(e) = true;
                changed = true;
                continue;
            end

            % Build edge list of all other active edges (1-edges not deleted + *-edges)
            other_u = []; other_v = [];
            for e2 = 1:n_edges
                if e2 == e, continue; end
                if b(e2) == 1 && is_deleted(e2), continue; end
                if b(e2) == 1 || b(e2) == 2
                    other_u(end+1) = su_all(e2); %#ok<AGROW>
                    other_v(end+1) = sv_all(e2); %#ok<AGROW>
                end
            end

            if ~bfs_connected(su, sv, other_u, other_v, n_super)
                % su and sv disconnected without e => e IS a bridge => keep
            else
                % su and sv still connected => e is NOT a bridge => delete
                is_deleted(e) = true;
                changed = true;
            end
        end
    end

    % ── Step 3: check every *-edge is a bridge or self-loop ───────────────
    % Active edges for connectivity: kept 1-edges + *-edges
    % For bridge check of each *-edge, use only *-edges (not 1-edges)
    % because 1-edges are already "resolved" — they're forced MST members.

    result = true;
    for e = 1:n_edges
        if b(e) ~= 2, continue; end   % only check *-edges

        su = su_all(e);
        sv = sv_all(e);

        % Self-loop: endpoints in same super-node => OK
        if su == sv
            continue;
        end

        % Bridge check: remove this *-edge, check connectivity through
        % remaining *-edges only
        other_u = []; other_v = [];
        for e2 = 1:n_edges
            if e2 == e, continue; end
            if b(e2) == 2   % only other *-edges
                other_u(end+1) = su_all(e2); %#ok<AGROW>
                other_v(end+1) = sv_all(e2); %#ok<AGROW>
            end
        end

        if ~bfs_connected(su, sv, other_u, other_v, n_super)
            % bridge *-edge => forced into MST but weight unknown => NOT a certificate
            result = false;
            return;
        end

        % *-edge is on a cycle => NOT a certificate
        result = false;
        return;
    end
end


% ── BFS connectivity check ────────────────────────────────────────────────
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


% ── Union-Find ────────────────────────────────────────────────────────────
function r = uf_find(parent, x)
    while parent(x) ~= x, x = parent(x); end
    r = x;
end

function parent = uf_union(parent, u, v)
    ru = uf_find(parent, u);
    rv = uf_find(parent, v);
    if ru ~= rv, parent(rv) = ru; end
end
