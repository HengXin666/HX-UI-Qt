#include "update/version.h"

int main() { return hxui::update::isNewer(QStringLiteral("0.2.0"), QStringLiteral("0.1.0")) ? 0 : 1; }
