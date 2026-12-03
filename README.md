** NOTE: README file written up using Claude Sonnet 5.5, all other code was done manually and without the use of any generative AI.

# Submodular goal values for MST identification (MATLAB)

Code for the exact goal values $Q_{ID}$ in Table 1 (Appendix E.3) of the paper.
For a graph with $m$ edges it builds the integer program of Bach et al. (2018) over all $3^m$ partial assignments, with each edge set to 0, 1 or * (unqueried), and solves it with Gurobi.

## Requirements
- MATLAB, with the Gurobi MATLAB interface and a license (free academic licenses exist)
- The MATLAB Graph toolbox, for `k5_isomorphism_comparison.m` only (`isisomorphic`)
- Keep all four files in one folder, or on the MATLAB path

## Files

| File | What it does |
|---|---|
| `goal_value_ilp_final.m` | Main script. Builds and solves the ILP for each graph, and prints the results table |
| `mst_certificate_K4.m` | Certificate test for MST **identification**. Works for any graph, despite the name |
| `mst_certificate_weight.m` | Stricter test for MST **weight determination** |
| `k5_isomorphism_comparison.m` | K5 only. Shrinks the ILP using automorphisms and compares four isomorphism definitions |

**Graphs** are given as an $M\times 2$ edge list, with vertices numbered from 1. Parallel edges (repeated rows) and self-loops are allowed.
A partial assignment `b` is a vector over the edges with entries 0, 1 or 2 (2 means *, unqueried).

**Certificate tests.** `mst_certificate_K4(b, edges)` contracts a spanning forest of the 0-edges and deletes all 1-edges. It returns true iff every remaining *-edge is a self-loop or a bridge. `mst_certificate_weight(b, edges)` returns true iff, after contracting the 0-edges, every *-edge is a self-loop. That is the condition for determining the MST weight.

**ILP.** The variables are $g(b)$ for every partial assignment $b$, plus $Q$. We minimize $Q$ subject to $g(\ast\cdots\ast)=0$, $g(b)=Q$ on certificates, $g(b)\le Q-1$ on non-certificates, and monotonicity and submodularity of $g$.

## Reproducing Table 1
1. In `goal_value_ilp_final.m`, set `PROBLEM = 'structure'` (line 25). This is the identification problem, which gives $Q_{ID}$. The setting `'weight'` gives the weight-determination version.
2. Run `goal_value_ilp_final.m`.

Output, by phase:
- **Phase 0:** sanity checks of the certificate test on small graphs.
- **Phase 1:** checks the ILP on Boolean functions with known goal values (OR, k-of-n, read-once DNFs).
- **Phases 2–3:** $Q$ for K4 and the other graphs in the table.
- **Phase 3b:** the table of rank×corank, $Q_{struct}$ and $Q_{weight}$ for each graph. In the table, `18*` means the solver timed out and the value is only an upper bound, and `>=18` means only an LP lower bound was found. Wheel W4 is reported this way.
- **Phase 4:** whether adding constraints for useless queries changes $Q$.

Timeouts are set by `LARGE_GRAPH_TIMEOUT_SECONDS` and `SMALL_GRAPH_TIMEOUT_SECONDS`.
Fan F5 is commented out because its 19,683 partial assignments were too large for our run.

## K5
The 59,049 partial assignments of K5 are too many for the ILP. `k5_isomorphism_comparison.m` merges partial assignments related by one of the 120 vertex permutations into 792 classes, and gives all members of a class the same goal value. This assumes an optimal goal function can be taken symmetric, which we have not proved, so the resulting $Q=35$ is a proven upper bound and equals $Q_{ID}(K_5)$ only under that assumption (see the table footnote in the paper). The script also compares three weaker notions of isomorphism (minor isomorphism with and without self-loops, and weighted-graph isomorphism).
