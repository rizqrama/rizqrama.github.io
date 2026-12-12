# egt_potential.R
# Potential games and evolutionary dynamics, Handbook of Game Theory vol. 4, ch. 13 (Sandholm 2015).
# Two-route commute (Part B), F^C3 (Part C), standard RPS (Figure 13.6), congestion toll (Example 13.17).
# Run from egt_potential_games/:  Rscript egt_potential.R
# Writes egt_potential_output.txt and assets/fig_*.png

library(deSolve)

seed <- 20261208
set.seed(seed)
sink("egt_potential_output.txt", split = TRUE)
cat("seed:", seed, "(only section L draws random numbers; every ODE is deterministic)\n")
cat("deSolve", as.character(packageVersion("deSolve")), "|", R.version.string, "\n")

pal  <- c(blue = "#0288d1", slate = "#455a64", amber = "#ffb300", red = "#d3220b", light = "#fff8e1")
cols <- unname(pal[c("blue", "amber", "red")])          # one colour per starting point
fig  <- function(name, w = 1600, h = 900) {
  png(file.path("assets", name), width = w, height = h, res = 150, bg = pal["light"])
}
hdr  <- function(s) cat("\n==========", s, "==========\n")
tol  <- list(rtol = 1e-10, atol = 1e-12)

# ---------------------------------------------------------------- A. The two-route game
hdr("A. Two-route game: c1(u) = 1 + 2u, c2(u) = 2 + u, F_i = -c_i")

cost   <- function(x) c(1 + 2 * x[1], 2 + x[2])                    # route delays
payoff <- function(x) -cost(x)                                     # F(x)
pot    <- function(x) -(x[1] + x[1]^2) - (2 * x[2] + x[2]^2 / 2)   # f(x), eq. 13.32
avgpay <- function(x) sum(x * payoff(x))                           # F-bar(x) = -average travel time
on_simplex <- function(x1) c(x1, 1 - x1)

# grad f = F, checked by central differences at a point off the simplex (full game on R^2_+)
x0 <- c(0.3, 0.9); h <- 1e-6
grad_num <- sapply(1:2, function(i) { e <- replace(c(0, 0), i, h); (pot(x0 + e) - pot(x0 - e)) / (2 * h) })
cat("at x = (0.3, 0.9): numerical grad f =", round(grad_num, 6), "| F(x) =", payoff(x0), "\n")
DF <- sapply(1:2, function(j) { e <- replace(c(0, 0), j, h); (payoff(x0 + e) - payoff(x0 - e)) / (2 * h) })
cat("DF(x) by differences (rows i, columns j):\n"); print(round(DF, 6))

# a profitable switch raises f: z = e2 - e1 at x1 = 0.9
xs <- on_simplex(0.9); z <- c(-1, 1)
cat("at x1 = 0.9: F =", payoff(xs), "| F2 - F1 =", sum(payoff(xs) * z),
    "| directional derivative of f along e2 - e1 =", round((pot(xs + h * z) - pot(xs - h * z)) / (2 * h), 6), "\n")

# ---------------------------------------------------------------- B. Hand-check numbers
hdr("B. Equilibrium, optimum, price of anarchy, KKT")

g      <- function(x1) pot(on_simplex(x1))                         # f along the simplex
xstar  <- uniroot(function(x1) diff(cost(on_simplex(x1))), c(0, 1), tol = 1e-14)$root
cat("Nash equilibrium x1* =", round(xstar, 6), "| costs there =", round(cost(on_simplex(xstar)), 6), "\n")
cat("f along x2 = 1 - x1 at x1 = 0, 1/2, 2/3, 1:",
    round(sapply(c(0, 0.5, 2/3, 1), g), 6), "\n")
cat("argmax of f on the simplex =", round(optimize(g, c(0, 1), maximum = TRUE, tol = 1e-12)$maximum, 6), "\n")
cat("second derivative of f along the simplex (by differences) =",
    round((g(0.5 + 1e-4) - 2 * g(0.5) + g(0.5 - 1e-4)) / 1e-8, 4), "\n")

avg_time <- function(x1) -avgpay(on_simplex(x1))
opt      <- optimize(avg_time, c(0, 1), tol = 1e-12)
cat("average travel time at the NE =", round(avg_time(xstar), 6), "\n")
cat("system optimum: x1 =", round(opt$minimum, 6), "| average travel time =", round(opt$objective, 6), "\n")
cat("price of anarchy = NE time / optimal time =", round(avg_time(xstar) / opt$objective, 6),
    "| Roughgarden-Tardos bound for affine costs = 4/3 =", round(4/3, 6), "\n")

kkt <- function(x) {                                               # 13.33a-c on the simplex
  Fx <- payoff(x); mu <- max(Fx[x > 0]); lambda <- mu - Fx
  cat(sprintf("  x = (%.4f, %.4f): F = (%.4f, %.4f), mu = %.4f, lambda = (%.4f, %.4f), KKT %s\n",
              x[1], x[2], Fx[1], Fx[2], mu, lambda[1], lambda[2],
              if (all(lambda >= -1e-12)) "holds" else "fails (a lambda is negative)"))
}
kkt(on_simplex(xstar)); kkt(on_simplex(0)); kkt(on_simplex(1))

# ---------------------------------------------------------------- C. Replicator dynamic
cat("\n(A one-step fall below 1e-12 is floating-point rounding, so it counts as no fall.)\n")
hdr("C. Replicator: xdot_i = x_i (F_i(x) - F-bar(x))")

# the state is x1 alone and x2 = 1 - x1, so the path cannot leave the simplex
replicator <- function(t, x1, parms) { x <- on_simplex(x1); list((x * (payoff(x) - avgpay(x)))[1]) }
starts <- c(0.05, 0.5, 0.95)
times  <- seq(0, 15, by = 0.05)
rep_paths <- lapply(starts, function(s) ode(s, times, replicator, NULL, rtol = tol$rtol, atol = tol$atol))
# The same paths for the Manim scenes of the replicator flow and the climb up f
write.csv(do.call(rbind, lapply(seq_along(starts), function(k) data.frame(start = starts[k], t = times,
  x1 = rep_paths[[k]][, 2], f = sapply(rep_paths[[k]][, 2], g)))), "assets/rep_paths.csv", row.names = FALSE)

show_t <- c(0, 1, 2, 5, 10, 15)
for (k in seq_along(starts)) {
  p <- rep_paths[[k]]; fx <- sapply(p[, 2], g)
  cat(sprintf("start x1 = %.2f | x1 at t = 15: %.6f | largest one-step fall in f: %.1e\n", starts[k], p[nrow(p), 2], max(0, -diff(fx))))
  cat("   f(x_t) at t =", show_t, ":", round(fx[match(show_t, times)], 5), "\n")
}
for (b in c(0, 1)) {
  xb <- on_simplex(b)
  cat(sprintf("x1 = %d: replicator velocity = %s | F1 - F2 = %.1f, so the state is a rest point but not a NE\n",
              b, replicator(0, b, NULL)[[1]], payoff(xb)[1] - payoff(xb)[2]))
}

fig("fig_replicator_f.png")
par(mfrow = c(1, 2), mar = c(4.5, 4.8, 3, 1), cex = 1)
plot(NA, xlim = range(times), ylim = c(0, 1), xlab = "time", ylab = "share on route 1, x1",
     main = "Replicator: every interior start reaches 2/3")
abline(h = xstar, lty = 2, col = pal["slate"])
for (k in seq_along(starts)) lines(times, rep_paths[[k]][, 2], col = cols[k], lwd = 3)
legend("right", legend = paste("start", starts), col = cols, lwd = 3, bty = "n")
fpaths <- lapply(rep_paths, function(p) sapply(p[, 2], g))
plot(NA, xlim = range(times), ylim = range(unlist(fpaths)), xlab = "time", ylab = "potential f(x_t)",
     main = "f rises along each path")
abline(h = g(xstar), lty = 2, col = pal["slate"])
for (k in seq_along(starts)) lines(times, fpaths[[k]], col = cols[k], lwd = 3)
invisible(dev.off())

# ---------------------------------------------------------------- D. Logit dynamic, eta = 0.1
hdr("D. Logit: xdot = L(F(x)) - x with eta = 0.1; perturbed potential f - v")

eta   <- 0.1
logit <- function(pi, eta) { w <- exp((pi - max(pi)) / eta); w / sum(w) }   # eq. 13.22
logit_dyn <- function(t, x1, parms) { x <- on_simplex(x1); list((logit(payoff(x), parms$eta) - x)[1]) }  # eq. 13.23
v     <- function(x, eta) eta * sum(x * log(x))                               # negated entropy
fv    <- function(x) pot(x) - v(x, eta)                                       # perturbed potential
gv    <- function(x1) fv(on_simplex(x1))

xlog <- uniroot(function(x1) x1 - logit(payoff(on_simplex(x1)), eta)[1], c(0.01, 0.99), tol = 1e-14)$root
cat("logit rest point x1 =", round(xlog, 6), "| NE x1* =", round(xstar, 6), "\n")
cat("argmax of f - v on the simplex =", round(optimize(gv, c(0.01, 0.99), maximum = TRUE, tol = 1e-12)$maximum, 6), "\n")
cat("f(NE) - f(logit rest point) =", signif(g(xstar) - g(xlog), 4), "\n")

ltimes <- seq(0, 10, by = 0.01)
log_paths <- lapply(starts, function(s) ode(s, ltimes, logit_dyn, list(eta = eta), rtol = tol$rtol, atol = tol$atol))
# The same paths for the Manim scene of f and f - v along logit paths
write.csv(do.call(rbind, lapply(seq_along(starts), function(k) data.frame(start = starts[k], t = ltimes,
  x1 = log_paths[[k]][, 2], f = sapply(log_paths[[k]][, 2], g), fv = sapply(log_paths[[k]][, 2], gv)))), "assets/logit_paths.csv", row.names = FALSE)
for (k in seq_along(starts)) {
  p <- log_paths[[k]]; fx <- sapply(p[, 2], g); fvx <- sapply(p[, 2], gv)
  cat(sprintf("start x1 = %.2f | x1 at t = 10: %.6f | largest one-step fall in f: %.1e | in f - v: %.1e\n",
              starts[k], p[nrow(p), 2], max(0, -diff(fx)), max(0, -diff(fvx))))
  if (starts[k] > xstar) {
    tc <- ltimes[which(p[, 2] <= xstar)[1]]
    cat(sprintf("   crosses x1 = 2/3 at t = %.2f | f falls by %.3e from its peak to t = 10\n", tc, max(fx) - fx[length(fx)]))
  }
}

fig("fig_logit_perturbed.png", w = 1800)
par(mfrow = c(1, 3), mar = c(4.5, 4.8, 3, 1), cex = 1)
plot(NA, xlim = range(ltimes), ylim = c(0, 1), xlab = "time", ylab = "share on route 1, x1",
     main = "Logit (eta = 0.1) settles below 2/3")
abline(h = xstar, lty = 2, col = pal["slate"]); abline(h = xlog, lty = 3, col = pal["slate"])
for (k in seq_along(starts)) lines(ltimes, log_paths[[k]][, 2], col = cols[k], lwd = 3)
legend("right", legend = paste("start", starts), col = cols, lwd = 3, bty = "n")
fvpaths <- lapply(log_paths, function(p) sapply(p[, 2], gv))
plot(NA, xlim = range(ltimes), ylim = range(unlist(fvpaths)), xlab = "time", ylab = "perturbed potential f - v",
     main = "f - v rises on every path")
for (k in seq_along(starts)) lines(ltimes, fvpaths[[k]], col = cols[k], lwd = 3)
p3 <- log_paths[[3]]; f3 <- sapply(p3[, 2], g)
plot(ltimes, f3, type = "l", col = cols[3], lwd = 3, xlim = c(0, 3), ylim = c(g(xlog) - 2e-4, g(xstar) + 1e-4),
     xlab = "time", ylab = "potential f(x_t)", main = "Zoom on f, start 0.95")
abline(h = c(g(xstar), g(xlog)), lty = c(2, 3), col = pal["slate"])
legend("bottomright", legend = c("f at the NE", "f at the logit rest point"), lty = c(2, 3), col = pal["slate"], bty = "n")
invisible(dev.off())

# ---------------------------------------------------------------- E. Standard RPS (Figure 13.6)
hdr("E. Standard Rock-Paper-Scissors, F(x) = A x (Example 13.5); logit eta = 0.08 as in Figure 13.6(iii)")

A_rps <- matrix(c(0, -1, 1,
                  1, 0, -1,
                  -1, 1, 0), 3, byrow = TRUE, dimnames = list(c("R", "P", "S"), c("R", "P", "S")))
rep3   <- function(t, x, A) { Fx <- drop(A %*% x); list(x * (Fx - sum(x * Fx))) }
logit3 <- function(t, x, A) list(logit(drop(A %*% x), 0.08) - x)
rps_starts <- list(c(0.4, 0.3, 0.3), c(0.55, 0.225, 0.225), c(0.7, 0.15, 0.15))
rps_rep <- lapply(rps_starts, function(s) ode(s, seq(0, 25, 0.01), rep3, A_rps, rtol = tol$rtol, atol = tol$atol))
rps_log <- lapply(rps_starts, function(s) ode(s, seq(0, 30, 0.01), logit3, A_rps, rtol = tol$rtol, atol = tol$atol))
# The same RPS paths for the Manim scene of replicator cycles against logit convergence
write.csv(rbind(do.call(rbind, lapply(seq_along(rps_starts), function(k) data.frame(dynamic = "replicator", start = k, rps_rep[[k]][, 1:4]))),
                do.call(rbind, lapply(seq_along(rps_starts), function(k) data.frame(dynamic = "logit", start = k, rps_log[[k]][, 1:4])))),
          "assets/rps_paths.csv", row.names = FALSE)
for (k in seq_along(rps_starts)) {
  pr <- rps_rep[[k]]; pl <- rps_log[[k]]
  cat(sprintf("start (%.3f, %.3f, %.3f) | replicator: xR*xP*xS at t = 0 and t = 25: %.6f, %.6f | logit: distance to (1/3, 1/3, 1/3) at t = 30: %.2e\n",
              rps_starts[[k]][1], rps_starts[[k]][2], rps_starts[[k]][3],
              prod(pr[1, 2:4]), prod(pr[nrow(pr), 2:4]), sqrt(sum((pl[nrow(pl), 2:4] - 1/3)^2))))
}

tri   <- function(x) cbind(x[, 3] + x[, 1] / 2, x[, 1] * sqrt(3) / 2)  # R top, P bottom left, S bottom right
frame <- function(main, labs) {
  plot(NA, xlim = c(-0.05, 1.05), ylim = c(-0.08, 0.95), asp = 1, axes = FALSE, xlab = "", ylab = "", main = main)
  polygon(c(0, 1, 0.5), c(0, 0, sqrt(3) / 2), border = pal["slate"], lwd = 2)
  text(c(0.5, -0.03, 1.03), c(sqrt(3) / 2 + 0.05, -0.04, -0.04), labs, font = 2)
}
fig("fig_rps.png")
par(mfrow = c(1, 2), mar = c(1, 1, 3, 1), cex = 1)
frame("Replicator: closed orbits", c("R", "P", "S"))
for (k in seq_along(rps_starts)) lines(tri(rps_rep[[k]][, 2:4]), col = cols[k], lwd = 2.5)
points(tri(matrix(1/3, 1, 3)), pch = 19, col = pal["slate"])
frame("Logit (eta = 0.08): spirals in to the NE", c("R", "P", "S"))
for (k in seq_along(rps_starts)) lines(tri(rps_log[[k]][, 2:4]), col = cols[k], lwd = 2.5)
points(tri(matrix(1/3, 1, 3)), pch = 19, col = pal["slate"])
invisible(dev.off())

# ---------------------------------------------------------------- F. F^C3 and its seven Nash equilibria
hdr("F. Coordination game F^C3(x) = diag(1, 2, 3) x, potential f^C3 = (x1^2 + 2 x2^2 + 3 x3^2) / 2")

a   <- c(1, 2, 3)
fc3 <- function(x) sum(a * x^2) / 2
supports <- unlist(lapply(1:3, function(k) combn(3, k, simplify = FALSE)), recursive = FALSE)
ne <- t(sapply(supports, function(S) { x <- numeric(3); mu <- 1 / sum(1 / a[S]); x[S] <- mu / a[S]; x }))
for (r in seq_len(nrow(ne))) {
  x <- ne[r, ]; Fx <- a * x; mu <- max(Fx); lambda <- mu - Fx
  S <- which(x > 0)
  rises <- if (length(S) > 1) { z <- numeric(3); z[S[1:2]] <- c(1, -1); fc3(x + 0.01 * z) > fc3(x) } else NA
  cat(sprintf("NE %d: x = (%.4f, %.4f, %.4f) | mu = %.4f | lambda = (%.4f, %.4f, %.4f) | f = %.4f | f rises along a support edge: %s\n",
              r, x[1], x[2], x[3], mu, lambda[1], lambda[2], lambda[3], fc3(x), ifelse(is.na(rises), "no direction (vertex)", rises)))
}
cat("interior NE times 11:", round(ne[7, ] * 11, 6), "\n")
# replicator paths for the U6 animation (prints nothing): starts near the interior equilibrium and across the simplex
fc3_starts <- rbind(c(.56, .27, .17), c(.53, .28, .19), c(.55, .26, .19), c(.54, .29, .17), c(.70, .20, .10), c(.40, .40, .20),
                    c(.30, .30, .40), c(.20, .50, .30), c(.45, .20, .35), c(.60, .30, .10), c(.25, .35, .40), c(.65, .15, .20))
write.csv(do.call(rbind, lapply(seq_len(nrow(fc3_starts)), function(k)
  data.frame(start = k, ode(fc3_starts[k, ], seq(0, 20, 0.02), rep3, diag(a), rtol = tol$rtol, atol = tol$atol)[, 1:4]))),
  "assets/fc3_paths.csv", row.names = FALSE)

fig("fig_fc3_contour.png", w = 1400, h = 1100)
par(mar = c(1, 1, 3, 1))
gx <- seq(0, 1, length.out = 401); gy <- seq(0, sqrt(3) / 2, length.out = 401)
zz <- outer(gx, gy, function(u, w) {
  x1 <- 2 * w / sqrt(3); x3 <- u - x1 / 2; x2 <- 1 - x1 - x3        # invert tri(): vertex 1 top, 2 left, 3 right
  ok <- x1 >= -1e-9 & x2 >= -1e-9 & x3 >= -1e-9
  ifelse(ok, (x1^2 + 2 * x2^2 + 3 * x3^2) / 2, NA)
})
image(gx, gy, zz, col = colorRampPalette(c(pal["blue"], pal["light"], pal["red"]))(60), asp = 1,
      xlim = c(-0.08, 1.08), ylim = c(-0.08, 0.95),
      axes = FALSE, xlab = "", ylab = "", main = "Potential f^C3 on the simplex, with its seven Nash equilibria")
contour(gx, gy, zz, nlevels = 14, add = TRUE, drawlabels = FALSE, col = pal["slate"])
polygon(c(0, 1, 0.5), c(0, 0, sqrt(3) / 2), border = pal["slate"], lwd = 2)
xy <- tri(ne[, c(1, 2, 3)])
points(xy, pch = ifelse(rowSums(ne > 0) == 1, 19, 21), bg = "white", col = "black", cex = 2)
text(c(0.5, -0.03, 1.03), c(sqrt(3) / 2 + 0.04, -0.04, -0.04), c("1", "2", "3"), font = 2, cex = 1.3)
legend("topright", legend = c("local maximiser (stable)", "KKT point, not a maximiser"),
       pch = c(19, 21), pt.bg = "white", bty = "n")
invisible(dev.off())

# ---------------------------------------------------------------- G. Congestion toll (Example 13.17)
hdr("G. Toll tau_i = x_i c_i'(x_i): tau1 = 2 x1, tau2 = x2")

toll       <- function(x) c(2 * x[1], x[2])
tolled_eq  <- uniroot(function(x1) { x <- on_simplex(x1); diff(cost(x) + toll(x)) }, c(0, 1), tol = 1e-14)$root
xt <- on_simplex(tolled_eq)
cat("no toll:   x1 =", round(xstar, 6), "| average travel time =", round(avg_time(xstar), 6), "\n")
cat("with toll: x1 =", round(tolled_eq, 6), "| average travel time =", round(avg_time(tolled_eq), 6),
    "| tolls =", round(toll(xt), 6), "| toll-inclusive costs =", round(cost(xt) + toll(xt), 6),
    "| average toll paid =", round(sum(xt * toll(xt)), 6), "\n")
cat("travel time saved per commuter =", round(avg_time(xstar) - avg_time(tolled_eq), 6),
    sprintf("(%.2f%%)", 100 * (1 - avg_time(tolled_eq) / avg_time(xstar))), "\n")
cat("check: the tolled equilibrium equals the system optimum:", isTRUE(all.equal(tolled_eq, opt$minimum, tolerance = 1e-6)), "\n")

fig("fig_toll.png")
par(mfrow = c(1, 2), mar = c(4.5, 4.8, 3, 1), cex = 1)
u <- seq(0, 1, by = 0.005)
c1 <- 1 + 2 * u; c2 <- 2 + (1 - u); c1t <- c1 + 2 * u; c2t <- c2 + (1 - u)
plot(NA, xlim = c(0, 1), ylim = range(c(c1, c2, c1t, c2t)), xlab = "share on route 1, x1",
     ylab = "cost a commuter faces", main = "Where the route costs cross")
lines(u, c1, col = pal["blue"], lwd = 3); lines(u, c2, col = pal["red"], lwd = 3)
lines(u, c1t, col = pal["blue"], lwd = 3, lty = 2); lines(u, c2t, col = pal["red"], lwd = 3, lty = 2)
abline(v = c(xstar, tolled_eq), col = pal["slate"], lty = 3)
legend("topleft", legend = c("route 1, no toll", "route 2, no toll", "route 1, delay + toll", "route 2, delay + toll"),
       col = pal[c("blue", "red", "blue", "red")], lty = c(1, 1, 2, 2), lwd = 3, bty = "n", cex = 0.85)
plot(u, sapply(u, avg_time), type = "l", lwd = 3, col = pal["slate"], xlab = "share on route 1, x1",
     ylab = "average travel time (toll excluded)", main = "The toll moves commuters to the optimum")
points(c(xstar, tolled_eq), c(avg_time(xstar), avg_time(tolled_eq)), pch = 19, cex = 1.8, col = pal[c("amber", "blue")])
legend("top", legend = sprintf(c("no toll: x1 = %.3f, time = %.3f", "toll: x1 = %.3f, time = %.3f"),
                               c(xstar, tolled_eq), c(avg_time(xstar), avg_time(tolled_eq))),
       pch = 19, col = pal[c("amber", "blue")], bty = "n", cex = 0.9)
invisible(dev.off())

# ---------------------------------------------------------------- H. Worked numbers for Part A2
hdr("H. Part A2: the two-route game at x1 = 0.9, and Example 13.4")

x9 <- on_simplex(0.9); F9 <- payoff(x9); Fb9 <- avgpay(x9)
Phi <- diag(2) - matrix(1, 2, 2) / 2
cat("x = (0.9, 0.1): F =", F9, "| F-bar =", Fb9, "| Phi F =", drop(Phi %*% F9), "| excess payoff F - F-bar =", F9 - Fb9, "\n")
pos <- function(a) pmax(a, 0)
rho_ppi <- outer(1:2, 1:2, function(i, j) x9[j] * pos(F9[j] - F9[i]))      # eq. 13.4, rho_ij
inflow  <- sapply(1:2, function(i) sum(x9 * rho_ppi[, i]))
outflow <- sapply(1:2, function(i) x9[i] * sum(rho_ppi[i, ]))
cat("pairwise proportional imitation: rho_12 =", rho_ppi[1, 2], "| rho_21 =", rho_ppi[2, 1],
    "| inflow =", inflow, "| outflow =", outflow, "| inflow - outflow =", inflow - outflow, "\n")
V_rep <- x9 * (F9 - Fb9)
cat("replicator V =", V_rep, "| V'F =", sum(V_rep * F9), "| Cov under uniform weights = V'F / n =", sum(V_rep * F9) / 2, "\n")
V_br  <- c(0, 1) - x9
cat("best response: M(F) = (0, 1) | V = M - x =", V_br, "| V'F =", sum(V_br * F9), "\n")
L9 <- logit(F9, 0.1)
cat("logit choice, eta = 0.1: L(F) =", signif(L9, 4), "| logit V = L - x =", signif(L9 - x9, 4), "\n")
cat("logit choice, eta = 1:   L(F) =", signif(logit(F9, 1), 4), "| eta = 10: L(F) =", signif(logit(F9, 10), 4), "\n")
ex9 <- F9 - Fb9
V_bnn <- pos(ex9) - x9 * sum(pos(ex9))                                      # eq. 13.28
V_smith <- sapply(1:2, function(i) sum(x9 * pos(F9[i] - F9)) - x9[i] * sum(pos(F9 - F9[i])))   # eq. 13.31
cat("BNN V =", V_bnn, "| V'F =", sum(V_bnn * F9), "\n")
cat("Smith V =", V_smith, "| V'F =", sum(V_smith * F9), "\n")
cat("rate of change of x1 at x1 = 0.9: replicator", V_rep[1], "| BNN", V_bnn[1], "| Smith", V_smith[1],
    "| best response", V_br[1], "| logit (eta = 0.1)", signif((L9 - x9)[1], 4), "\n")

FC2 <- function(x) c(x[1], 2 * x[2]); FHD <- function(x) c(2 * x[2] - x[1], x[2])
eqC2 <- uniroot(function(x1) diff(FC2(on_simplex(x1))), c(0, 1), tol = 1e-14)$root
eqHD <- uniroot(function(x1) diff(FHD(on_simplex(x1))), c(0, 1), tol = 1e-14)$root
cat("Example 13.4: F^C2 at (0.5, 0.5) =", FC2(c(0.5, 0.5)), "| mixed equilibrium x1 =", round(eqC2, 6),
    "| F^HD at (0.5, 0.5) =", FHD(c(0.5, 0.5)), "| Hawk-Dove equilibrium xH =", round(eqHD, 6), "\n")
x0 <- on_simplex(0); F0 <- payoff(x0)
cat("normal cone at x1 = 0 is {y : y1 <= y2}; F(0, 1) =", F0, "| F1 <= F2:", F0[1] <= F0[2], "\n")

cat("x1 = 0.9: unweighted mean of F, the amount Phi subtracts =", mean(payoff(on_simplex(0.9))), "\n")

# ---------------------------------------------------------------- I. Stag hunt as a population game (Tadelis 5.2.1)
hdr("I. Stag hunt: A = [5 0; 3 3], F_S = 5 xS, F_H = 3")

A_sh  <- matrix(c(5, 0, 3, 3), 2, byrow = TRUE)
F_sh  <- function(xS) drop(A_sh %*% c(xS, 1 - xS))
xmix  <- uniroot(function(xS) diff(F_sh(xS)), c(0, 1), tol = 1e-14)$root
f_sh  <- function(xS) integrate(function(t) sapply(t, function(u) -diff(F_sh(u))), 0, xS)$value  # book eq. 3.13
cat("mixed equilibrium xS =", round(xmix, 6), "\n")
cat("two-strategy potential f(xS) = integral of F_S - F_H: f(0) =", round(f_sh(0), 6), "| f(0.6) =", round(f_sh(xmix), 6),
    "| f(1) =", round(f_sh(1), 6), "\n")
rep_sh <- function(t, xS, parms) { x <- c(xS, 1 - xS); Fx <- drop(A_sh %*% x); list((x * (Fx - sum(x * Fx)))[1]) }
for (s0 in c(0.55, 0.65)) {
  p <- ode(s0, seq(0, 20, 0.1), rep_sh, NULL, rtol = tol$rtol, atol = tol$atol)
  cat(sprintf("replicator from xS = %.2f: xS at t = 20 is %.6f\n", s0, p[nrow(p), 2]))
}

# ---------------------------------------------------------------- J. Part D checks
hdr("J. Part D: logit as tanh; three colleagues updated together or in turn")

x <- on_simplex(0.9); Fx <- payoff(x); L <- logit(Fx, 0.1)
cat("x1 = 0.9, eta = 0.1: L1 - L2 =", signif(L[1] - L[2], 6),
    "| tanh((F1 - F2) / (2 eta)) =", signif(tanh((Fx[1] - Fx[2]) / 0.2), 6), "\n")

# Three colleagues on a path 1 - 2 - 3, so row sums d = (1, 2, 1) and W = D^-1 A is asymmetric (w12 = 1, w21 = 1/2).
# No private term, pull J = 1.5 (the 2 Dec joint fits have sum |gamma| of 1.37 and 1.51). Coding +-1: m_i = tanh(J sum_j w_ij m_j).
# Candidate weighted potential Phi(m) = (J/2) m'Am - sum_i d_i G(m_i), G(m) = m atanh(m) + log(1 - m^2) / 2 (so G' = atanh):
# dPhi/dm_i = d_i (J sum_j w_ij m_j - atanh(m_i)), zero exactly at the fixed point, and Phi is concave in each m_i alone.
J3 <- 1.5; A3 <- matrix(c(0, 1, 0,  1, 0, 1,  0, 1, 0), 3, byrow = TRUE); d3 <- rowSums(A3); W3 <- A3 / d3
G   <- function(m) m * atanh(m) + log(1 - m^2) / 2
Phi <- function(m) J3 / 2 * drop(t(m) %*% A3 %*% m) - sum(d3 * G(m))
cat("path 1-2-3: J =", J3, "| d =", d3, "| w12 =", W3[1, 2], "w21 =", W3[2, 1], "\n")
m0 <- c(0.9, -0.9, 0.9); f3 <- function(m) sprintf("(%7.4f, %7.4f, %7.4f)", m[1], m[2], m[3])
cat("start m =", f3(m0), "Phi =", round(Phi(m0), 4), "\n")
cat("together (everyone updates from the old m, as in eq_check.R and solve_RE):\n")
m <- m0
for (t in 1:60) { m <- tanh(J3 * drop(W3 %*% m)); if (t <= 2 || t >= 59) cat(sprintf("  t = %2d: m = %s, Phi = %.4f\n", t, f3(m), Phi(m))) }
cat("in turn (person 1, then 2, then 3, each sees the newest m):\n")
m <- m0; Ps <- Phi(m)
for (t in 1:40) for (i in 1:3) { m[i] <- tanh(J3 * sum(W3[i, ] * m)); Ps <- c(Ps, Phi(m))
  if (t == 1) cat(sprintf("  t = 1, person %d: m = %s, Phi = %.4f\n", i, f3(m), Phi(m))) }
cat(sprintf("  after 40 rounds: m = %s, Phi = %.4f; largest one-step fall in Phi = %.1e\n", f3(m), Phi(m), max(0, -diff(Ps))))

# ---------------------------------------------------------------- K. Foundation numbers
hdr("K. Foundation numbers for the Math blocks")

cat("K1 gradient by difference quotient, df/dx1 at x = (0.3, 0.9), exact -1.6:\n")
for (h in c(0.1, 0.01, 0.001)) cat(sprintf("  h = %-6g (f(x1 + h, x2) - f(x)) / h = %.4f\n", h, (pot(c(0.3 + h, 0.9)) - pot(c(0.3, 0.9))) / h))

cat("K2 left Riemann sums of the route-1 area, integral of (1 + 2z) from 0 to 2/3, exact 10/9 =", round(10/9, 6), ":\n")
for (n in c(4, 16, 64, 256)) { dz <- (2/3) / n; z <- (0:(n - 1)) * dz
  cat(sprintf("  n = %3d strips: sum = %.6f\n", n, sum((1 + 2 * z) * dz))) }

cat("K3 at the equilibrium x = (2/3, 1/3): area under the cost curve against the rectangle u c(u)\n")
a1 <- 2/3 + (2/3)^2; a2 <- 2 * (1/3) + (1/3)^2 / 2; r1 <- (2/3) * 7/3; r2 <- (1/3) * 7/3
cat(sprintf("  route 1: area %.6f, rectangle %.6f | route 2: area %.6f, rectangle %.6f\n", a1, r1, a2, r2))
cat(sprintf("  sums: areas %.6f (= -f), rectangles %.6f (= average travel time)\n", a1 + a2, r1 + r2))

cat("K4 Dafermos and Sparrow check with monomial costs c_l(u) = a_l u^k, a = (1, 2):\n")
for (k in c(1, 2)) for (x1 in c(0.2, 0.5, 0.8)) { u <- c(x1, 1 - x1); ak <- c(1, 2)
  fk <- -sum(ak * u^(k + 1) / (k + 1)); Fb <- -sum(u * ak * u^k)
  cat(sprintf("  k = %d, x1 = %.1f: f = %.6f, F-bar = %.6f, f / F-bar = %.6f\n", k, x1, fk, Fb, fk / Fb)) }

hfun <- function(x1) x1 * (1 - x1) * (2 - 3 * x1)          # replicator on the two-route simplex
cat("K5 slope of the replicator velocity h(x1) = x1 (1 - x1) (2 - 3 x1) by central differences:\n")
for (x1 in c(0, 2/3, 1)) cat(sprintf("  h'(%.4f) = %.6f\n", x1, (hfun(x1 + 1e-6) - hfun(x1 - 1e-6)) / 2e-6))

cat("K6 RPS replicator at the centre, in coordinates (x1, x2) with x3 = 1 - x1 - x2:\n")
rps2 <- function(y) { x <- c(y, 1 - sum(y)); Fx <- drop(A_rps %*% x); (x * (Fx - sum(x * Fx)))[1:2] }
Jc <- sapply(1:2, function(j) { e <- c(0, 0); e[j] <- 1e-6; (rps2(c(1, 1) / 3 + e) - rps2(c(1, 1) / 3 - e)) / 2e-6 })
print(round(Jc, 6)); ev <- eigen(Jc)$values
cat(sprintf("  eigenvalues: %.6f %+.6fi and %.6f %+.6fi | 1/sqrt(3) = %.6f\n", Re(ev[1]), Im(ev[1]), Re(ev[2]), Im(ev[2]), 1 / sqrt(3)))

cat("K7 exponential clock with rate R = 1: P(ring within 0.1) = 1 - exp(-0.1) =", round(1 - exp(-0.1), 6),
    "| mean wait 1/R = 1\n")

cat("K8 F^C3 replicator, linearised at each of the seven equilibria (coordinates x1, x2; x3 = 1 - x1 - x2):\n")
c3rep <- function(y) { x <- c(y, 1 - sum(y)); Fx <- a * x; (x * (Fx - sum(x * Fx)))[1:2] }
for (r in seq_len(nrow(ne))) {
  y <- ne[r, 1:2]
  J <- sapply(1:2, function(j) { e <- c(0, 0); e[j] <- 1e-6; (c3rep(y + e) - c3rep(y - e)) / 2e-6 })
  ev <- sort(Re(eigen(J)$values))
  kind <- if (all(ev < 0)) "sink (asymptotically stable)" else if (all(ev > 0)) "source" else "saddle"
  cat(sprintf("  support {%s}: eigenvalues %.6f, %.6f -> %s\n", paste(which(ne[r, ] > 0), collapse = ", "), ev[1], ev[2], kind))
}
cat("K9 quadratic form z' H z on the tangent space, z = (1, -1, 0), (0, 1, -1), (1, 1, -2):\n")
for (z in list(c(1, -1, 0), c(0, 1, -1), c(1, 1, -2)))
  cat(sprintf("  z = (%s): f^C3 gives %g (H = diag(1, 2, 3)); two-route f restricted to z = (1, -1) gives %g\n",
              paste(z, collapse = ", "), sum(a * z^2), sum(c(-2, -1) * c(1, -1)^2)))

cat("K10 Cournot profit v1 = 90 q1 - q1^2 - q1 q2 with q2 = 30: difference quotient [v1(q1 + h) - v1(q1)] / h\n")
v1 <- function(q1, q2 = 30) 90 * q1 - q1^2 - q1 * q2
for (q1 in c(20, 30))
  cat(sprintf("  q1 = %d: h = 1, 0.1, 0.01 give %s | derivative 90 - 2 q1 - q2 = %d\n", q1,
              paste(sprintf("%.2f", sapply(c(1, 0.1, 0.01), function(h) (v1(q1 + h) - v1(q1)) / h)), collapse = ", "),
              90 - 2 * q1 - 30))
cat(sprintf("  v1(20) = %d, v1(30) = %d, v1(40) = %d | second derivative = -2\n", v1(20), v1(30), v1(40)))

cat("K11 expected values: fair die =", mean(1:6), "| coin paying 2 or -1 =", sum(c(0.5, 0.5) * c(2, -1)),
    sprintf("| stag hunt at x_S = 0.6: E[stag] = %.1f, E[hare] = %.1f\n", 5 * 0.6, 3 * 0.6 + 3 * 0.4))

# ---------------------------------------------------------------- L. Simulation: the finite population against the mean dynamic
hdr("L. Simulation: N commuters with exponential clocks and pairwise proportional imitation")
set.seed(seed)
cat("seed reset to", seed, "| clock rate R = 2 per commuter | switch probability x_j [F_j - F_i]_+ / R | start x1 = 0.2\n")
sim_path <- function(N, T = 10) {
  n1 <- round(0.2 * N); t <- 0; out_t <- 0; out_x <- n1 / N
  while (t < T) {
    t <- t + rexp(1, 2 * N)                                   # next ring anywhere in the population
    x <- c(n1, N - n1) / N; Fx <- payoff(x)
    i <- if (runif(1) < x[1]) 1 else 2                        # whose clock rang
    j <- if (runif(1) < x[1]) 1 else 2                        # the opponent sampled
    if (j != i && runif(1) < max(Fx[j] - Fx[i], 0) / 2) n1 <- n1 + if (j == 1) 1 else -1
    out_t <- c(out_t, t); out_x <- c(out_x, n1 / N)
  }
  list(t = out_t, x = out_x)
}
grid <- seq(0, 10, by = 0.05)
ode_path <- ode(0.2, grid, replicator, NULL, rtol = tol$rtol, atol = tol$atol)[, 2]
sims <- lapply(c(50, 500, 5000), sim_path)
for (k in seq_along(sims)) {
  xs <- approx(sims[[k]]$t, sims[[k]]$x, grid, method = "constant", rule = 2)$y
  cat(sprintf("  N = %4d: %6d revision opportunities, largest gap from the mean dynamic on [0, 10] = %.4f, x1 at t = 10 = %.4f\n",
              c(50, 500, 5000)[k], length(sims[[k]]$t) - 1, max(abs(xs - ode_path)), tail(xs, 1)))
}
cat("  mean dynamic (replicator) x1 at t = 10 =", round(tail(ode_path, 1), 6), "\n")
# The same runs on a 0.01 time grid, for the Manim animation of Theorem 13.4 (N = 0 marks the mean dynamic)
fine <- seq(0, 10, by = 0.01)
write.csv(rbind(data.frame(N = 0, t = fine, x1 = ode(0.2, fine, replicator, NULL, rtol = tol$rtol, atol = tol$atol)[, 2]),
                do.call(rbind, lapply(seq_along(sims), function(k) data.frame(N = c(50, 500, 5000)[k], t = fine,
                  x1 = approx(sims[[k]]$t, sims[[k]]$x, fine, method = "constant", rule = 2)$y)))),
          "assets/sim_paths.csv", row.names = FALSE)

fig("fig_markov_lln.png")
par(mar = c(4.5, 4.8, 3, 1), cex = 1)
plot(grid, ode_path, type = "l", lwd = 4, col = pal["slate"], ylim = c(0, 0.85), xlab = "time t",
     ylab = "share on route 1, x1", main = "More commuters, closer to the mean dynamic (Theorem 13.4)")
for (k in seq_along(sims)) lines(sims[[k]]$t, sims[[k]]$x, type = "s", col = cols[k], lwd = 2)
abline(h = 2/3, lty = 2, col = pal["slate"])
legend("bottomright", legend = c("mean dynamic (replicator)", "N = 50", "N = 500", "N = 5000"),
       col = c(pal["slate"], cols), lwd = c(4, 2, 2, 2), bty = "n")
invisible(dev.off())

fig("fig_area_cost.png")
par(mfrow = c(1, 2), mar = c(4.5, 4.8, 3, 1), cex = 1)
for (r in 1:2) {
  u <- seq(0, 1, by = 0.005); cu <- if (r == 1) 1 + 2 * u else 2 + u; us <- if (r == 1) 2/3 else 1/3
  cs <- if (r == 1) 1 + 2 * us else 2 + us; ar <- if (r == 1) a1 else a2
  plot(u, cu, type = "l", lwd = 3, col = pal[if (r == 1) "blue" else "red"], ylim = c(0, 3.2),
       xlab = sprintf("flow on route %d", r), ylab = "cost (delay)",
       main = sprintf("Route %d: area %.3f, rectangle %.3f", r, ar, us * cs))
  uu <- u[u <= us]; polygon(c(0, uu, us), c(0, if (r == 1) 1 + 2 * uu else 2 + uu, 0), col = adjustcolor(pal["amber"], 0.5), border = NA)
  rect(0, 0, us, cs, border = pal["slate"], lty = 2, lwd = 2)
  legend("topleft", legend = c("area under the cost curve (enters f)", "rectangle u c(u) (enters travel time)"),
         fill = c(adjustcolor(pal["amber"], 0.5), NA), border = c(NA, pal["slate"]), bty = "n", cex = 0.85)
}
invisible(dev.off())

cat("\nFigures written to assets/: fig_replicator_f.png, fig_logit_perturbed.png, fig_rps.png, fig_fc3_contour.png, fig_toll.png, fig_markov_lln.png, fig_area_cost.png\n")
sink()
