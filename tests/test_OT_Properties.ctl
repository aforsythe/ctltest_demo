// Tests written in CTL instead of YAML. Use this when a test needs a loop, or
// needs to check a value partway through a calculation.
//
// Each test is a function with no parameters that returns void. Inside it,
// call the testkit functions to do the checking:
//
//   testkit::expect_near_f(got, expected, limit)   the two are this close
//   testkit::expect_true(condition)                the condition holds
//
// test_OT_Properties_suite.yaml lists which of these functions to run.

ctlversion 1;

import "testkit";          // comes with ctltest
import "OT_Encoding";
import "OT_Tonescale";
import "OT_Colorspace";

namespace test_OT_Properties
{

// Encoding a value and then decoding it should give the same value back.
void
test_encode_then_decode()
{
    for (int i = 0; i <= 20; i = i + 1)
    {
        float fi  = i;
        float x   = fi / 20.0;
        float enc = OT_Encoding::linear_to_srgb(x);
        float dec = OT_Encoding::srgb_to_linear(enc);
        testkit::expect_near_f(dec, x, 1e-5);
    }
}

// A brighter input should never give a darker output.
void
test_tonescale_never_goes_down()
{
    OT_Tonescale::TSParams p;
    p.exposure    = 1.0;
    p.white_point = 4.0;
    p.shoulder    = 0.25;

    float prev = OT_Tonescale::tonescale(0.0, p);
    for (int i = 1; i <= 100; i = i + 1)
    {
        float fi   = i;
        float x    = fi * 0.05;
        float curr = OT_Tonescale::tonescale(x, p);
        testkit::expect_true(curr >= prev);
        prev = curr;
    }
}

// Converting RGB to XYZ and back should give the same RGB.
void
test_rgb_to_xyz_and_back()
{
    float R = 0.42;
    float G = 0.18;
    float B = 0.65;

    float X;
    float Y;
    float Z;
    OT_Colorspace::rec709_rgb_to_xyz(R, G, B, X, Y, Z);

    float R2;
    float G2;
    float B2;
    OT_Colorspace::xyz_to_rec709_rgb(X, Y, Z, R2, G2, B2);

    testkit::expect_near_f(R2, R, 1e-5);
    testkit::expect_near_f(G2, G, 1e-5);
    testkit::expect_near_f(B2, B, 1e-5);
}

// Check a value in the middle of the calculation, not only the final answer.
void
test_middle_grey_step_by_step()
{
    float enc = 0.5;
    float lin = OT_Encoding::srgb_to_linear(enc);

    testkit::expect_true(lin > 0.20);
    testkit::expect_true(lin < 0.22);

    OT_Tonescale::TSParams p;
    p.exposure    = 1.0;
    p.white_point = 4.0;
    p.shoulder    = 0.25;
    float ts = OT_Tonescale::tonescale(lin, p);

    testkit::expect_true(ts > 0.10);
    testkit::expect_true(ts < 0.20);
}

} // namespace test_OT_Properties
