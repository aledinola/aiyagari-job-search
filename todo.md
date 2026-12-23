# TODO

- [ ] Consider adopting the following naming convention.

| Object | Convention | Example |
| --- | --- | --- |
| Scalar | No suffix | `q_min` |
| Vector | `_vec` | `theta_vec` |
| Matrix | `_mat` | `transition_mat` |
| Grid | `_grid` | `a_grid` |
| Table | `_table` | `fit_table` |
| Structure | PascalCase | `ModelMoments` |

Keep `_grid` for grids even when they are numerical vectors. It conveys their economic and computational purpose more precisely than `_vec`.
