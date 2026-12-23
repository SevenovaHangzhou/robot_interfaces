# Complete ReferenceBounds for the corresponding admitted polynomial segment.
# Navigation computes these from the final transmitted request using admit_trajectory().
# RT-Control checks limits and stopping feasibility without recomputing interval bounds.
# Physical module1..4 order. All values finite; magnitude bounds nonnegative.
float64[4] steering_min_angle              # rad
float64[4] steering_max_angle              # rad, minimum <= maximum
float64[12] steering_derivative_bounds     # module-major: |rate|, |acceleration|, |jerk|; rad/s^n
float64[8] wheel_derivative_bounds         # module-major: |speed|, |acceleration|; m/s^n
float64[3] planar                         # translation speed, acceleration, jerk; m/s^n
float64[3] angular                        # angular speed, acceleration, jerk; rad/s^n
float64[3] equivalent                     # farthest-module-radius equivalent norms; m/s^n
float64 centripetal                       # |omega| * |planar velocity|; m/s^2
