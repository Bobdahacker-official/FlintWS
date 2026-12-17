"""Homogeneous stripline odd-mode model for C1 inner copper.

The symmetry plane at x=0 is a virtual ground for opposite excitations.
Solve for one strip at +1 V between grounded planes in a vacuum, then
scale its capacitance by Dk for TEM propagation in a uniform dielectric.
Lengths in micrometres. Unit depth into the page.
"""

import csv
import math
import numpy as np
from scipy.sparse import diags, kron, eye
from scipy.sparse.linalg import spsolve
from integrity import DK, WIDTH, GAP, SPACING, FOIL, SIGNAL

EPS0 = 8.8541878128e-12
C0 = 299792458


def odd_impedance(width, pitch, h, t, er, step=1):
    if min(width, h, t, er, step) <= 0 or pitch <= width:
        raise ValueError("Bad stripline dimensions")
    # Count interior nodes only. The outer wall lies four plane gaps beyond the strip.
    start = round((pitch - width) / (2 * step))
    stop = start + round(width / step)
    gap = round(h / step)
    copper = round(t / step)
    ny, nx = 2 * gap + copper - 1, stop + 4 * gap
    u = np.zeros((ny, nx))
    u[gap - 1 : gap + copper, start - 1 : stop] = 1
    u = u.ravel()

    def laplace(n):
        return diags([-1.0, 2.0, -1.0], [-1, 0, 1], shape=(n, n), dtype=float)

    K = (kron(eye(ny), laplace(nx)) + kron(laplace(ny), eye(nx))).tocsr()
    free = u == 0
    rhs = -(K @ u)[free]
    u[free] = spsolve(K[free][:, free], rhs)
    # Discrete flux integrated at the +1 V conductor yields charge per metre.
    c_vacuum = EPS0 * (u @ (K @ u))
    return 1 / (C0 * c_vacuum * math.sqrt(er))


def model():
    sections = {(SPACING[i - 1], FOIL[i], SPACING[i]) for i in SIGNAL}
    if len(sections) != 1:
        raise ValueError("Model each different signal layer cross-section separately")
    h, t, h2 = sections.pop()
    if h != h2:
        raise ValueError("Symmetric stripline model requires equal plane spacings")
    with open("Impedance.csv", "w") as f:
        out = csv.writer(f, lineterminator="\n")
        out.writerow(
            [
                "Nominal ohms",
                "Width um",
                "Gap um",
                "Pitch um",
                "Plane gap um",
                "Foil um",
                "Dk",
                "Zdiff ohms",
                "Difference percent",
                "Mesh change ohms",
            ]
        )
        for nominal, width in WIDTH.items():
            for pitch in (GAP, 500):
                coarse, fine = [
                    2 * odd_impedance(width, pitch, h, t, DK, step) for step in (2, 1)
                ]
                error = 100 * (fine / nominal - 1)
                if abs(error) > 5 or abs(coarse - fine) > 1:
                    raise ValueError(
                        f"Inspect {nominal} ohm cross-section at {pitch} um pitch: {coarse} / {fine}"
                    )
                out.writerow(
                    [
                        nominal,
                        width,
                        pitch - width,
                        pitch,
                        h,
                        t,
                        DK,
                        f"{fine:.2f}",
                        f"{error:+.2f}",
                        f"{abs(coarse-fine):.3f}",
                    ]
                )


if __name__ == "__main__":
    model()
