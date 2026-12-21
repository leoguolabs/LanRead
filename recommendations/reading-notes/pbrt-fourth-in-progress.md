# 《Physically Based Rendering》第四版阅读记录（进行中）

## 2026-12-21 代码片段索引标题符号补读

对[代码片段索引](https://www.pbr-book.org/4ed/Index_of_Fragments.html) 的 SVG 按本次 DOM 顺序分三批视觉查看：0–89（90 项）、90–179（90 项）、180–241（62 项），共 242 项。它们均在指向书中片段的链接标题内，主要为坐标、角度、偏导、消光系数、方向与采样参数；有少数撇号和简单等式，例如指数换底表达。页面没有 `div.displaymath` 或 `math` 元素；本次视觉检查未发现索引中独立展开的新推导，但未逐一打开所有 242 个目标链接，也不能证明目录外或其他表示形式没有遗漏。仅完成该索引标题 SVG 的覆盖，不表示完成全书数学证明、代码执行或所有图注检查。

## 2026-12-21 两幅图与目录、索引复核

- [图 7.12 官网原始 SVG](https://www.pbr-book.org/4ed/Primitives_and_Intersection_Acceleration/pha07f12.svg) 本轮重新视觉查看，完整色条 (a) 标 0、100、200，(b) 标 0、5、10、15；与此前补读记录一致。[图所在正文](https://www.pbr-book.org/4ed/Primitives_and_Intersection_Acceleration/Bounding_Volume_Hierarchies.html) 将两图分别用于节点访问与三角形相交测试的可视化，数值只属于示例。
- 图 2.1 先前已有补读记录明确写明随机与分层两种画面的底部都已查看；本轮没有重新定位到两幅交互原图，因此只保留此前记录，不声称本轮重新视觉核对。
- [目录](https://www.pbr-book.org/4ed/contents.html) 本次 DOM 检出 0 个 SVG、0 个 `math` 或 `div.displaymath`，图片仅网站标志；[标识符索引](https://www.pbr-book.org/4ed/Index_of_Identifiers.html) 也为 0 个 SVG、0 个此类显示式。[代码片段索引](https://www.pbr-book.org/4ed/Index_of_Fragments.html) 有 242 个 SVG，全部位于指向书内 `fragment-` 锚点的链接中；抽查前 6 项为片段标题中的余弦、坐标等符号。这些是先前按 `.fragmentname` 排除的标题符号，尚未逐项视觉核读，不能因此称索引数学全部已读。目录外页面及其他数学排版也未排除。

## 2026-12-21 在线附录 A–C 附页行内 SVG 补读

按 DOM 顺序筛选不在 `div.displaymath`、`.legend` 和 `.fragmentname` 内的 SVG，逐项目视；索引和数量仅适用于本次加载及筛选方式。零项仅表示本次筛选未检出 SVG。

- 附录 A [首页](https://www.pbr-book.org/4ed/Sampling_Algorithms.html) 0 项、[Further Reading](https://www.pbr-book.org/4ed/Sampling_Algorithms/Further_Reading.html) 3 项（0–2）、[Exercises](https://www.pbr-book.org/4ed/Sampling_Algorithms/Exercises.html) 1 项（0）：随机样本、区间与条件概率。
- 附录 B [首页](https://www.pbr-book.org/4ed/Utilities.html) 0 项、[Further Reading](https://www.pbr-book.org/4ed/Utilities/Further_Reading.html) 1 项（0）、[Exercises](https://www.pbr-book.org/4ed/Utilities/Exercises.html) 2 项（0–1）：矩阵与图像尺寸。
- 附录 C [首页](https://www.pbr-book.org/4ed/Processing_the_Scene_Description.html) 0 项、[Further Reading](https://www.pbr-book.org/4ed/Processing_the_Scene_Description/Further_Reading.html) 0 项、[Exercises](https://www.pbr-book.org/4ed/Processing_the_Scene_Description/Exercises.html) 1 项（0）：坐标符号。

以上合计 8 项已视觉查看；未做习题或独立验证。序言与目录所列各章及附录首页、Further Reading 和 Exercises 的此筛选范围已逐页检查，但目录、索引或目录外其他页面及图注、代码片段名、图片内文字和其他数学排版方式不在此覆盖范围，不能据此称全书公式已核完。

## 2026-12-21 第 12–16 章附页行内 SVG 补读

按 DOM 顺序筛选不在 `div.displaymath`、`.legend` 和 `.fragmentname` 内的 SVG，逐项目视；索引和数量仅适用于本次加载及筛选方式。零项仅表示本次筛选未检出 SVG。

- 第 12 章[首页](https://www.pbr-book.org/4ed/Light_Sources.html) 0 项、[Further Reading](https://www.pbr-book.org/4ed/Light_Sources/Further_Reading.html) 1 项（0）、[Exercises](https://www.pbr-book.org/4ed/Light_Sources/Exercises.html) 0 项。
- 第 13 章[首页](https://www.pbr-book.org/4ed/Light_Transport_I_Surface_Reflection.html) 0 项、[Further Reading](https://www.pbr-book.org/4ed/Light_Transport_I_Surface_Reflection/Further_Reading.html) 0 项、[Exercises](https://www.pbr-book.org/4ed/Light_Transport_I_Surface_Reflection/Exercises.html) 1 项（0）。
- 第 14 章[首页](https://www.pbr-book.org/4ed/Light_Transport_II_Volume_Rendering.html) 0 项、[Further Reading](https://www.pbr-book.org/4ed/Light_Transport_II_Volume_Rendering/Further_Reading.html) 1 项（0）、[Exercises](https://www.pbr-book.org/4ed/Light_Transport_II_Volume_Rendering/Exercises.html) 1 项（0）。
- 第 15 章[首页](https://www.pbr-book.org/4ed/Wavefront_Rendering_on_GPUs.html) 1 项（0）、[Further Reading](https://www.pbr-book.org/4ed/Wavefront_Rendering_on_GPUs/Further_Reading.html) 0 项、[Exercises](https://www.pbr-book.org/4ed/Wavefront_Rendering_on_GPUs/Exercises.html) 1 项（0）。
- 第 16 章[首页](https://www.pbr-book.org/4ed/Retrospective_and_the_Future.html) 和 [Further Reading](https://www.pbr-book.org/4ed/Retrospective_and_the_Future/Further_Reading.html) 各 0 项；官网目录未列该章 Exercises，未将其计为已查。

以上合计 6 项已视觉查看，分别涉及余弦、面积、消光、图像尺寸和区间；未做习题或独立验证。图注、代码片段名、显示公式和图片内文字不在本轮范围。下一断点为在线附录 A 的首页、Further Reading 和 Exercises。

## 2026-12-21 第 8–11 章附页行内 SVG 补读

按 DOM 顺序筛选不在 `div.displaymath`、`.legend` 和 `.fragmentname` 内的 SVG，逐项目视；索引和数量仅适用于本次加载及筛选方式。零项仅表示本次筛选未检出 SVG。

- 第 8 章[首页](https://www.pbr-book.org/4ed/Sampling_and_Reconstruction.html) 0 项、[Further Reading](https://www.pbr-book.org/4ed/Sampling_and_Reconstruction/Further_Reading.html) 13 项（0–12，其中两项为撇号）、[Exercises](https://www.pbr-book.org/4ed/Sampling_and_Reconstruction/Exercises.html) 0 项；涉及采样维度和数字网参数。
- 第 9 章[首页](https://www.pbr-book.org/4ed/Reflection_Models.html) 0 项、[Further Reading](https://www.pbr-book.org/4ed/Reflection_Models/Further_Reading.html) 21 项（0–20）、[Exercises](https://www.pbr-book.org/4ed/Reflection_Models/Exercises.html) 16 项（0–15）；涉及微表面分布、发丝散射及折射。
- 第 10 章[首页](https://www.pbr-book.org/4ed/Textures_and_Materials.html) 2 项（0–1）、[Further Reading](https://www.pbr-book.org/4ed/Textures_and_Materials/Further_Reading.html) 1 项（0）、[Exercises](https://www.pbr-book.org/4ed/Textures_and_Materials/Exercises.html) 0 项；涉及纹理及空间坐标。
- 第 11 章[首页](https://www.pbr-book.org/4ed/Volume_Scattering.html) 0 项、[Further Reading](https://www.pbr-book.org/4ed/Volume_Scattering/Further_Reading.html) 0 项、[Exercises](https://www.pbr-book.org/4ed/Volume_Scattering/Exercises.html) 2 项（0–1），涉及吸收与散射系数。

以上合计 55 项已视觉查看；未做习题或独立验证。图注、代码片段名、显示公式和图片内文字不在本轮范围。下一断点为第 12 章首页、Further Reading 和 Exercises。

## 2026-12-21 第 4–7 章附页行内 SVG 补读

按 DOM 顺序筛选不在 `div.displaymath`、`.legend` 和 `.fragmentname` 内的 SVG，逐项目视；索引和数量仅适用于本次加载及筛选方式。零项仅表示本次筛选未检出 SVG。

- 第 4 章[首页](https://www.pbr-book.org/4ed/Radiometry,_Spectra,_and_Color.html) 4 项（0–3）、[Further Reading](https://www.pbr-book.org/4ed/Radiometry,_Spectra,_and_Color/Further_Reading.html) 1 项（0）、[Exercises](https://www.pbr-book.org/4ed/Radiometry,_Spectra,_and_Color/Exercises.html) 4 项（0–3），涉及波长、色度与辐射单位。
- 第 5 章[首页](https://www.pbr-book.org/4ed/Cameras_and_Film.html)、[Further Reading](https://www.pbr-book.org/4ed/Cameras_and_Film/Further_Reading.html)、[Exercises](https://www.pbr-book.org/4ed/Cameras_and_Film/Exercises.html) 各 0 项。
- 第 6 章[首页](https://www.pbr-book.org/4ed/Shapes.html) 0 项、[Further Reading](https://www.pbr-book.org/4ed/Shapes/Further_Reading.html) 4 项（0–3）、[Exercises](https://www.pbr-book.org/4ed/Shapes/Exercises.html) 27 项（0–26），涉及误差界、二次曲面与坐标变换；矩阵逆须存在。
- 第 7 章[首页](https://www.pbr-book.org/4ed/Primitives_and_Intersection_Acceleration.html) 2 项（0–1）、[Further Reading](https://www.pbr-book.org/4ed/Primitives_and_Intersection_Acceleration/Further_Reading.html) 11 项（0–10）、[Exercises](https://www.pbr-book.org/4ed/Primitives_and_Intersection_Acceleration/Exercises.html) 1 项（0），涉及节点索引、渐近复杂度与样本规模。

以上合计 54 项已视觉查看；未做习题或独立验证。图注、代码片段名、显示公式和图片内文字不在本轮范围。下一断点为第 8 章首页、Further Reading 和 Exercises。

## 2026-12-21 序言及第 1–3 章附页行内 SVG 补读

按 DOM 顺序筛选不在 `div.displaymath`、`.legend` 和 `.fragmentname` 内的 SVG，逐项目视；索引和数量仅适用于本次加载及筛选方式，筛选结果可能包含非公式符号。

- [序言](https://www.pbr-book.org/4ed/Preface.html)、[序言 Further Reading](https://www.pbr-book.org/4ed/Preface/Further_Reading.html)、[第 1 章首页](https://www.pbr-book.org/4ed/Introduction.html)、[第 1 章 Further Reading](https://www.pbr-book.org/4ed/Introduction/Further_Reading.html)、[第 1 章 Exercises](https://www.pbr-book.org/4ed/Introduction/Exercises.html) 各 0 项，仅表示未检出符合筛选条件的 SVG。
- [第 2 章首页](https://www.pbr-book.org/4ed/Monte_Carlo_Integration.html) 2 项（0–1），涉及函数和积分；[Further Reading](https://www.pbr-book.org/4ed/Monte_Carlo_Integration/Further_Reading.html) 2 项（0–1），画面均为撇号；[Exercises](https://www.pbr-book.org/4ed/Monte_Carlo_Integration/Exercises.html) 10 项（0–9），涉及非负函数、绝对值与复杂度。未做习题。
- [第 3 章首页](https://www.pbr-book.org/4ed/Geometry_and_Transformations.html) 0 项；[Further Reading](https://www.pbr-book.org/4ed/Geometry_and_Transformations/Further_Reading.html) 3 项（0–2），涉及坐标与左右乘矩阵约定；[Exercises](https://www.pbr-book.org/4ed/Geometry_and_Transformations/Exercises.html) 0 项。

共筛选 17 项已视觉查看，以上零项不代表页面没有其他形式数学。图注、代码片段名、图片内文字及其他未筛选形式不在本轮范围；下一断点为第 4 章首页、Further Reading 和 Exercises。

## 2026-12-21 在线附录 C 行内数学补读

按 DOM 顺序筛选不在 `div.displaymath`、`.legend` 和 `.fragmentname` 内的数学 SVG；索引和数量仅适用于本次加载及筛选方式。

- [C.1 Tokenizing and Parsing](https://www.pbr-book.org/4ed/Processing_the_Scene_Description/Tokenizing_and_Parsing.html)、[C.3 BasicScene and Final Object Creation](https://www.pbr-book.org/4ed/Processing_the_Scene_Description/BasicScene_and_Final_Object_Creation.html)、[C.4 Adding New Object Implementations](https://www.pbr-book.org/4ed/Processing_the_Scene_Description/Adding_New_Object_Implementations.html) 各 0 项，仅表示本次筛选未检出此类 SVG。
- [C.2 Managing the Scene Description](https://www.pbr-book.org/4ed/Processing_the_Scene_Description/Managing_the_Scene_Description.html) 1 项（0），已视觉查看，为线性复杂度符号。

以上仅为筛选出的行内 SVG 的视觉覆盖；不包括显示公式、图注、代码片段名或图片中的文字，也未运行代码。正文和在线附录的小节页面此筛选范围已逐节查看，下一断点是章节首页、Further Reading、Exercises、序言及其他非小节页面的同范围行内 SVG；不能据此称全书数学内容已完成。

## 2026-12-21 在线附录 B 行内数学补读

按 DOM 顺序筛选不在 `div.displaymath`、`.legend` 和 `.fragmentname` 内的数学 SVG，逐项目视；索引和数量仅适用于本次加载及筛选方式。

- [B.1 System Startup, Cleanup, and Options](https://www.pbr-book.org/4ed/Utilities/System_Startup,_Cleanup,_and_Options.html) 和 [B.7 Statistics](https://www.pbr-book.org/4ed/Utilities/Statistics.html) 各 0 项，仅表示本次筛选未检出此类 SVG。
- [B.2 Mathematical Infrastructure](https://www.pbr-book.org/4ed/Utilities/Mathematical_Infrastructure.html) 157 项（0–156）：数值函数、舍入、二次方程、均值方差、Bézier、随机数范围和区间算术；根式、零分母、舍入与区间边界条件须保留。此前独立显示式方差、下标与区间上界疑点仍待核勘误。
- [B.3 User Interaction](https://www.pbr-book.org/4ed/Utilities/User_Interaction.html) 14 项（0–13）：字符编码和文本解析相关数值。
- [B.4 Containers and Memory Management](https://www.pbr-book.org/4ed/Utilities/Containers_and_Memory_Management.html) 5 项（0–4）：索引、位数和空间范围。
- [B.5 Images](https://www.pbr-book.org/4ed/Utilities/Images.html) 49 项（0–48）：图像坐标、像素重采样、滤波和颜色编码；sRGB 的分段阈值不可简化成单一幂函数。
- [B.6 Parallelism](https://www.pbr-book.org/4ed/Utilities/Parallelism.html) 5 项（0–4）：串行比例和理想并行加速上限；不包含实际调度与通信开销。

以上合计 230 项仅为筛选出的行内 SVG 的视觉覆盖；不包括显示公式、图注、代码片段名或图片中的文字，也未独立证明公式或运行代码。下一断点为在线附录 C.1 同范围行内 SVG；其他非小节页面的行内数学尚未覆盖。

## 2026-12-21 在线附录 A 行内数学补读

按 DOM 顺序筛选不在 `div.displaymath`、`.legend` 和 `.fragmentname` 内的数学 SVG，逐项目视；索引和数量仅适用于本次加载及筛选方式。

- [A.1 The Alias Method](https://www.pbr-book.org/4ed/Sampling_Algorithms/The_Alias_Method.html) 47 项（0–46）：离散概率、别名表、构造及采样复杂度；概率须正确归一化，复杂度分别对应构建与采样。
- [A.2 Reservoir Sampling](https://www.pbr-book.org/4ed/Sampling_Algorithms/Reservoir_Sampling.html) 5 项（0–4）：逐项保留与替换概率；空输入无样本可返回。
- [A.3 The Rejection Method](https://www.pbr-book.org/4ed/Sampling_Algorithms/The_Rejection_Method.html) 17 项（0–16）：目标密度、提议密度、上界及接受条件；提议分布必须覆盖目标，且上界有效。
- [A.4 Sampling 1D Functions](https://www.pbr-book.org/4ed/Sampling_Algorithms/Sampling_1D_Functions.html) 100 项（0–99）：指数、正态、截断、逆 CDF 与分段分布；端点和零概率区间须妥善处理。此前 smoothstep 累计函数分母的疑点仍待核原文约定及勘误。
- [A.5 Sampling Multidimensional Functions](https://www.pbr-book.org/4ed/Sampling_Algorithms/Sampling_Multidimensional_Functions.html) 129 项（0–128）：圆盘、球面、半球、球冠及二维分布的边缘与条件采样；须区分面积和立体角测度，条件密度分母不能为零。

以上合计 298 项仅为筛选出的行内 SVG 的视觉覆盖；不包括显示公式、图注、代码片段名或图片中的文字，也未独立证明公式或运行代码。下一断点为在线附录 B.1 同范围行内 SVG；其他非小节页面的行内数学尚未覆盖。

## 2026-12-21 第十六章行内数学补读

按 DOM 顺序筛选不在 `div.displaymath`、`.legend` 和 `.fragmentname` 内的数学 SVG，逐项目视；索引和数量仅适用于本次加载及筛选方式。

- [16.1 pbrt over the Years](https://www.pbr-book.org/4ed/Retrospective_and_the_Future/pbrt_over_the_Years.html) 9 项（0–8）：书中各版本、硬件与渲染场景的性能倍数；这些比较依赖所述条件。
- [16.2 Design Alternatives](https://www.pbr-book.org/4ed/Retrospective_and_the_Future/Design_Alternatives.html) 4 项（0–3）：特定比较倍数及参数坐标。
- [16.3 Emerging Topics](https://www.pbr-book.org/4ed/Retrospective_and_the_Future/Emerging_Topics.html) 48 项（0–47）：前向与逆向映射、损失、参数、Jacobian 及积分相关符号；可微、积分交换与收敛需满足条件。此前显示式梯度更新符号疑点仍待核作者勘误。
- [16.4 The Future](https://www.pbr-book.org/4ed/Retrospective_and_the_Future/The_Future.html) 和 [16.5 Conclusion](https://www.pbr-book.org/4ed/Retrospective_and_the_Future/Conclusion.html) 各 0 项，仅表示本次筛选未检出此类 SVG。

以上合计 61 项仅为筛选出的行内 SVG 的视觉覆盖；不包括显示公式、图注、代码片段名或图片中的文字，也未独立证明公式或运行代码。下一断点为在线附录 A.1 同范围行内 SVG；其他非小节页面的行内数学也未在这一轮覆盖。

## 2026-12-21 第十五章行内数学补读

按 DOM 顺序筛选不在 `div.displaymath`、`.legend` 和 `.fragmentname` 内的数学 SVG，逐项目视；索引和数量仅适用于本次加载及筛选方式。

- [15.1 Mapping Path Tracing to the GPU](https://www.pbr-book.org/4ed/Wavefront_Rendering_on_GPUs/Mapping_Path_Tracing_to_the_GPU.html) 5 项（0–4）：书中具体硬件场景的倍数及近似数值；不能当作所有设备的性能保证。
- [15.2 Implementation Foundations](https://www.pbr-book.org/4ed/Wavefront_Rendering_on_GPUs/Implementation_Foundations.html) 0 项，仅表示本次筛选未检出此类 SVG。
- [15.3 Path Tracer Implementation](https://www.pbr-book.org/4ed/Wavefront_Rendering_on_GPUs/Path_Tracer_Implementation.html) 5 项（0–4）：像素坐标、路径参数、透射估计与吞吐量符号。

以上合计 10 项仅为筛选出的行内 SVG 的视觉覆盖；不包括显示公式、图注、代码片段名或图片中的文字，也未独立证明公式或运行代码。下一断点为第 16.1 节同范围行内 SVG。

## 2026-12-21 第十四章行内数学补读

按 DOM 顺序筛选不在 `div.displaymath`、`.legend` 和 `.fragmentname` 内的数学 SVG，逐项目视；索引和数量仅适用于本次加载及筛选方式。

- [14.1 The Equation of Transfer](https://www.pbr-book.org/4ed/Light_Transport_II_Volume_Rendering/The_Equation_of_Transfer.html) 169 项（0–168）：消光、主控透射率、空碰撞、分段采样及路径测度；主控消光须覆盖实际消光，事件密度须使用对应测度。
- [14.2 Volume Scattering Integrators](https://www.pbr-book.org/4ed/Light_Transport_II_Volume_Rendering/Volume_Scattering_Integrators.html) 121 项（0–120）：光谱采样、路径概率、比例跟踪、直接光和多重重要性采样；相关密度必须覆盖贡献，光谱通道权重不能混用。
- [14.3 Scattering from Layered Materials](https://www.pbr-book.org/4ed/Light_Transport_II_Volume_Rendering/Scattering_from_Layered_Materials.html) 101 项（0–100）：分层深度、透射率、边界反射透射、方向采样和内部散射；均匀介质公式只适用于其假设，掠射方向与退化概率须另处理。

以上合计 391 项仅为筛选出的行内 SVG 的视觉覆盖；不包括显示公式、图注、代码片段名或图片中的文字，也未独立证明公式或运行代码。下一断点为第 15.1 节同范围行内 SVG。

## 2026-12-21 第十三章行内数学补读

按 DOM 顺序筛选不在 `div.displaymath`、`.legend` 和 `.fragmentname` 内的数学 SVG，逐项目视；索引和数量仅适用于本次加载及筛选方式。

- [13.1 The Light Transport Equation](https://www.pbr-book.org/4ed/Light_Transport_I_Surface_Reflection/The_Light_Transport_Equation.html) 84 项（0–83）：辐亮度、反射、可见性、面积测度、路径及散射分量；简单封闭环境的级数需满足收敛条件。
- [13.2 Path Tracing](https://www.pbr-book.org/4ed/Light_Transport_I_Surface_Reflection/Path_Tracing.html) 58 项（0–57）：路径概率、俄罗斯轮盘、面积与方向密度及几何项；概率分母须非零并覆盖相关贡献。
- [13.3 A Simple Path Tracer](https://www.pbr-book.org/4ed/Light_Transport_I_Surface_Reflection/A_Simple_Path_Tracer.html) 10 项（0–9）：路径贡献、光源选择概率及可见性。
- [13.4 A Better Path Tracer](https://www.pbr-book.org/4ed/Light_Transport_I_Surface_Reflection/A_Better_Path_Tracer.html) 35 项（0–34）：光源与 BSDF 采样、权重和路径存活；多重重要性采样的概率密度与权重需使用一致测度。

以上合计 187 项仅为筛选出的行内 SVG 的视觉覆盖；不包括显示公式、图注、代码片段名或图片中的文字，也未独立证明公式或运行代码。下一断点为第 14.1 节同范围行内 SVG。

## 2026-12-21 第十二章行内数学补读

按 DOM 顺序筛选不在 `div.displaymath`、`.legend` 和 `.fragmentname` 内的数学 SVG，逐项目视；索引和数量仅适用于本次加载及筛选方式。

- [12.1 Light Interface](https://www.pbr-book.org/4ed/Light_Sources/Light_Interface.html) 3 项（0–2）：光通量及光源局部坐标。
- [12.2 Point Lights](https://www.pbr-book.org/4ed/Light_Sources/Point_Lights.html) 24 项（0–23）：角度范围、点光源和聚光灯方向、面积与立体角转换；角度边界和变换分母条件需保留。
- [12.3 Distant Lights](https://www.pbr-book.org/4ed/Light_Sources/Distant_Lights.html) 5 项（0–4），[12.4 Area Lights](https://www.pbr-book.org/4ed/Light_Sources/Area_Lights.html) 5 项（0–4）：方向、辐亮度、面积、通量与面光源参数；理想方向光的冲激须按相应测度理解。
- [12.5 Infinite Area Lights](https://www.pbr-book.org/4ed/Light_Sources/Infinite_Area_Lights.html) 32 项（0–31）：环境方向映射、均匀球面密度和二维坐标 Jacobian；映射边界和奇异位置需注意。
- [12.6 Light Sampling](https://www.pbr-book.org/4ed/Light_Sources/Light_Sampling.html) 64 项（0–63）：光源选择概率、方向和角度界、距离衰减与方向锥；选择概率须覆盖有贡献的光源，启发式不保证任意场景最优。

以上合计 133 项仅为筛选出的行内 SVG 的视觉覆盖；不包括显示公式、图注、代码片段名或图片中的文字，也未独立证明公式或运行代码。下一断点为第 13.1 节同范围行内 SVG。

## 2026-12-21 第十一章行内数学补读

按 DOM 顺序筛选不在 `div.displaymath`、`.legend` 和 `.fragmentname` 内的数学 SVG，逐项目视；索引和数量仅适用于本次加载及筛选方式。

- [11.1 Volume Scattering Processes](https://www.pbr-book.org/4ed/Volume_Scattering/Volume_Scattering_Processes.html) 29 项（0–28）：吸收、散射、射出、消光和相函数；涉及总消光的倒数时须考虑零消光情况。
- [11.2 Transmittance](https://www.pbr-book.org/4ed/Volume_Scattering/Transmittance.html) 79 项（0–78）：透射率、光学厚度、概率估计、主控消光和空碰撞；主控消光需覆盖真实消光，估计后再取指数不自动保持无偏。
- [11.3 Phase Functions](https://www.pbr-book.org/4ed/Volume_Scattering/Phase_Functions.html) 35 项（0–34）：散射方向、角度、各向异性参数及采样；接近零的参数应按相应极限或实现处理，方向符号需遵照书中约定。
- [11.4 Media](https://www.pbr-book.org/4ed/Volume_Scattering/Media.html) 56 项（0–55）：介质属性、空间网格、射线区间和主控消光；非均匀介质的主控界应满足覆盖条件。

以上合计 199 项仅为筛选出的行内 SVG 的视觉覆盖；不包括显示公式、图注、代码片段名或图片中的文字，也未独立证明公式或运行代码。下一断点为第 12.1 节同范围行内 SVG。

## 2026-12-21 第十章行内数学补读

按 DOM 顺序筛选不在 `div.displaymath`、`.legend` 和 `.fragmentname` 内的数学 SVG，逐项目视；索引和数量仅适用于本次加载及筛选方式。

- [10.1 Texture Sampling and Antialiasing](https://www.pbr-book.org/4ed/Textures_and_Materials/Texture_Sampling_and_Antialiasing.html) 165 项（0–164）：纹理与屏幕坐标映射、微分、局部线性近似、最小二乘以及反射折射光线微分；矩阵可逆及局部近似条件需保留。
- [10.2 Texture Coordinate Generation](https://www.pbr-book.org/4ed/Textures_and_Materials/Texture_Coordinate_Generation.html) 40 项（0–39）：二维与三维坐标映射、偏导、缩放和投影；球极点、原点及角度分支处可能有奇异或不连续。
- [10.3 Texture Interface and Basic Textures](https://www.pbr-book.org/4ed/Textures_and_Materials/Texture_Interface_and_Basic_Textures.html) 0 项，仅表示本次筛选未检出此类 SVG。
- [10.4 Image Texture](https://www.pbr-book.org/4ed/Textures_and_Materials/Image_Texture.html) 38 项（0–37）：纹理层级、滤波坐标、椭圆范围和权重；退化椭圆及归一化分母条件需考虑。
- [10.5 Material Interface and Implementations](https://www.pbr-book.org/4ed/Textures_and_Materials/Material_Interface_and_Implementations.html) 61 项（0–60）：法线、位移、扰动后位置、切线及有限差分；差分步长须非零，近似依局部变化和步长。

以上合计 304 项仅为筛选出的行内 SVG 的视觉覆盖；不包括显示公式、图注、代码片段名或图片中的文字，也未独立证明公式或运行代码。下一断点为第 11.1 节同范围行内 SVG。

## 2026-12-21 第九章行内数学补读

按 DOM 顺序筛选不在 `div.displaymath`、`.legend` 和 `.fragmentname` 内的数学 SVG，逐项目视；索引和数量仅适用于本次加载及筛选方式。

- [9.1 BSDF Representation](https://www.pbr-book.org/4ed/Reflection_Models/BSDF_Representation.html) 29 项（0–28），[9.2 Diffuse Reflection](https://www.pbr-book.org/4ed/Reflection_Models/Diffuse_Reflection.html) 3 项（0–2）：入射与出射方向、坐标、冲激和漫反射；冲激应按分布与对应测度理解。
- [9.3 Specular Reflection and Transmission](https://www.pbr-book.org/4ed/Reflection_Models/Specular_Reflection_and_Transmission.html) 75 项（0–74），[9.4 Conductor BRDF](https://www.pbr-book.org/4ed/Reflection_Models/Conductor_BRDF.html) 16 项（0–15），[9.5 Dielectric BSDF](https://www.pbr-book.org/4ed/Reflection_Models/Dielectric_BSDF.html) 22 项（0–21）：反射折射方向、折射率比、Fresnel 项及薄介质；全反射和方向约定须分别处理。
- [9.6 Roughness Using Microfacet Theory](https://www.pbr-book.org/4ed/Reflection_Models/Roughness_Using_Microfacet_Theory.html) 134 项（0–133），[9.7 Rough Dielectric BSDF](https://www.pbr-book.org/4ed/Reflection_Models/Rough_Dielectric_BSDF.html) 18 项（0–17）：微表面法线分布、遮蔽、采样和粗糙折射；掠射角、零粗糙度、折射率方向及退化分母需要注意。
- [9.8 Measured BSDFs](https://www.pbr-book.org/4ed/Reflection_Models/Measured_BSDFs.html) 91 项（0–90）：测量方向、重采样和可见法线分布；有限测量不等于任意方向的精确真值。
- [9.9 Scattering from Hair](https://www.pbr-book.org/4ed/Reflection_Models/Scattering_from_Hair.html) 244 项（0–243）：发丝坐标、不同路径阶数、反射、透射、吸收、纵向和方位分布；内部反射级数和角度条件须按模型保留。

以上合计 632 项仅为筛选出的行内 SVG 的视觉覆盖；不包括显示公式、图注、代码片段名或图片中的文字，也未独立证明公式或运行代码。下一断点为第 10.1 节同范围行内 SVG。

## 2026-12-21 第八章行内数学补读

按 DOM 顺序筛选不在 `div.displaymath`、`.legend` 和 `.fragmentname` 内的数学 SVG，逐项目视；索引和数量仅适用于本次加载及筛选方式。

- [8.1 Sampling Theory](https://www.pbr-book.org/4ed/Sampling_and_Reconstruction/Sampling_Theory.html) 122 项（0–121）：傅里叶变换、冲激梳、卷积、带限重建与功率谱。无损重建依带限和采样条件。
- [8.2 Sampling and Integration](https://www.pbr-book.org/4ed/Sampling_and_Reconstruction/Sampling_and_Integration.html) 69 项（0–68）：积分估计、采样频谱、差异度和误差阶；渐近界依维度、采样构造及函数条件。
- [8.3 Sampling Interface](https://www.pbr-book.org/4ed/Sampling_and_Reconstruction/Sampling_Interface.html) 3 项（0–2），[8.4 Independent Sampler](https://www.pbr-book.org/4ed/Sampling_and_Reconstruction/Independent_Sampler.html) 1 项（0），[8.5 Stratified Sampler](https://www.pbr-book.org/4ed/Sampling_and_Reconstruction/Stratified_Sampler.html) 7 项（0–6）：样本维度、区间、随机状态和分层样本。
- [8.6 Halton Sampler](https://www.pbr-book.org/4ed/Sampling_and_Reconstruction/Halton_Sampler.html) 148 项（0–147）：基数展开、反向数字、置换、像素索引及差异度；理论渐近量不等于任意单幅图像的误差保证。
- [8.7 Sobol’ Samplers](https://www.pbr-book.org/4ed/Sampling_and_Reconstruction/Sobol_Samplers.html) 94 项（0–93）：二进制数字、生成矩阵、采样区间和打乱；矩阵反演等结论须相应可逆条件。
- [8.8 Image Reconstruction](https://www.pbr-book.org/4ed/Sampling_and_Reconstruction/Image_Reconstruction.html) 43 项（0–42）：采样权重、滤波范围、高斯与三次滤波参数、连续性。此前独立显示式高斯积分符号疑点仍待核作者勘误。

以上合计 487 项仅为筛选出的行内 SVG 的视觉覆盖；不包括显示公式、图注、代码片段名或图片中的文字，也未独立证明公式或运行代码。下一断点为第 9.1 节同范围行内 SVG。

## 2026-12-21 第七章行内数学补读

按 DOM 顺序筛选不在 `div.displaymath`、`.legend` 和 `.fragmentname` 内的数学 SVG，逐项目视；索引和数量仅适用于本次加载及筛选方式。

- [7.1 Primitive Interface and Geometric Primitives](https://www.pbr-book.org/4ed/Primitives_and_Intersection_Acceleration/Primitive_Interface_and_Geometric_Primitives.html) 1 项（0）：射线交点参数。
- [7.2 Aggregates](https://www.pbr-book.org/4ed/Primitives_and_Intersection_Acceleration/Aggregates.html) 0 项；仅说明本次筛选未检出此类 SVG。
- [7.3 Bounding Volume Hierarchies](https://www.pbr-book.org/4ed/Primitives_and_Intersection_Acceleration/Bounding_Volume_Hierarchies.html) 79 项（0–78）：树节点数量、建树成本、表面积启发式和 Morton 位交错；表面积比的概率估计依书中射线分布等假设，不保证任意场景的实际性能。

以上合计 80 项仅为筛选出的行内 SVG 的视觉覆盖；不包括显示公式、图注、代码片段名或图片中的文字，也未独立证明公式或运行代码。此前记录图 7.12 色条小字待核，本轮未重新核图。下一断点为第 8.1 节同范围行内 SVG。

## 2026-12-21 第六章行内数学补读

按 DOM 顺序筛选不在 `div.displaymath`、`.legend` 和 `.fragmentname` 内的数学 SVG，逐项目视；索引和数量仅适用于本次加载及筛选方式。

- [6.1 Basic Shape Interface](https://www.pbr-book.org/4ed/Shapes/Basic_Shape_Interface.html) 51 项（0–50）：射线参数、平面相交、区间和坐标变换；平行射线及零除需区分。
- [6.2 Spheres](https://www.pbr-book.org/4ed/Shapes/Spheres.html) 137 项（0–136）：球面参数、二次方程、偏导数、局部几何、截取与立体角采样；球面极点、球内观察点及退化分母需分别处理。
- [6.3 Cylinders](https://www.pbr-book.org/4ed/Shapes/Cylinders.html) 26 项（0–25），[6.4 Disks](https://www.pbr-book.org/4ed/Shapes/Disks.html) 29 项（0–28）：圆柱与圆盘的高度、角度、半径、截取及交点参数；平行和平面退化情况不能直接套用普通除法。
- [6.5 Triangle Meshes](https://www.pbr-book.org/4ed/Shapes/Triangle_Meshes.html) 256 项（0–255）：顶点边面、相交与重心坐标、纹理导数、立体角和球面三角形采样；退化几何、奇异 UV 与相关分母需留意。
- [6.6 Bilinear Patches](https://www.pbr-book.org/4ed/Shapes/Bilinear_Patches.html) 129 项（0–128）：双线性参数、求交、偏导、曲面面积和采样；退化切向量及零 Jacobian 不可忽略。
- [6.7 Curves](https://www.pbr-book.org/4ed/Shapes/Curves.html) 89 项（0–88）：控制点、曲线参数、投影、边测试、曲面偏导及法线；退化端点和零长度需另处理。
- [6.8 Managing Rounding Error](https://www.pbr-book.org/4ed/Shapes/Managing_Rounding_Error.html) 302 项（0–301）：浮点表示、误差模型、γ 界、球与三角形求交误差和交点偏移；相对误差的零分母、次正规数与溢出，以及 γ 界的条件均须保留。

以上合计 1019 项仅为筛选出的行内 SVG 的视觉覆盖；不包括显示公式、图注、代码片段名或图片中的文字，也未独立证明公式或运行代码。下一断点为第 7.1 节同范围行内 SVG。

## 2026-12-21 第五章行内数学补读

按 DOM 顺序筛选不在 `div.displaymath`、`.legend` 和 `.fragmentname` 内的数学 SVG，逐项目视；索引和数量仅适用于本次加载及筛选方式。

- [5.1 Camera Interface](https://www.pbr-book.org/4ed/Cameras_and_Film/Camera_Interface.html) 13 项（0–12）：相机坐标、二维样本区间和相机位置等符号。
- [5.2 Projective Camera Models](https://www.pbr-book.org/4ed/Cameras_and_Film/Projective_Camera_Models.html) 85 项（0–84）：投影坐标、视场、焦距、像距、光圈与焦平面；其中透视除法及薄透镜关系的分母须满足非零等适用条件。
- [5.3 Spherical Camera](https://www.pbr-book.org/4ed/Cameras_and_Film/Spherical_Camera.html) 14 项（0–13）：球面角度、二维样本与球面映射；非线性映射不能直接等同于 4×4 投影矩阵。
- [5.4 Film and Imaging](https://www.pbr-book.org/4ed/Cameras_and_Film/Film_and_Imaging.html) 85 项（0–84）：照度和光圈几何、光谱响应与 XYZ 变换、滤波器采样与权重；使用密度相除时需要非零密度，带负瓣滤波器需保留符号。

以上合计 197 项仅为筛选出的行内 SVG 的视觉覆盖；不包括显示公式、图注、代码片段名或图片中的文字，也未独立证明公式或运行代码。下一断点为第 6.1 节同范围行内 SVG。

## 2026-12-21 第四章行内数学补读

按 DOM 顺序筛选不在 `div.displaymath`、`.legend` 和 `.fragmentname` 内的数学 SVG，逐项目视；索引和数量仅适用于本次加载及筛选方式。

- [4.1 Radiometry](https://www.pbr-book.org/4ed/Radiometry,_Spectra,_and_Color/Radiometry.html) 69 项（0–68）：波长、光通量、辐照度、辐射强度、辐亮度、投影面积及光度单位。该页光速写为 299,472,458 m/s，而 4.4 写为 299,792,458 m/s；前者疑似笔误，尚未核对勘误。
- [4.2 Working with Radiometric Integrals](https://www.pbr-book.org/4ed/Radiometry,_Spectra,_and_Color/Working_with_Radiometric_Integrals.html) 53 项（0–52）：半球积分、球坐标立体角、余弦投影与面积和立体角转换；转换依赖对应几何和方向条件。
- [4.3 Surface Reflection](https://www.pbr-book.org/4ed/Radiometry,_Spectra,_and_Color/Surface_Reflection.html) 38 项（0–37）：入射与出射方向、BRDF 对称关系、透射和表面间散射；方向和测度不能混同。
- [4.4 Light Emission](https://www.pbr-book.org/4ed/Radiometry,_Spectra,_and_Color/Light_Emission.html) 26 项（0–25）：光视效率、黑体温度与相关常量、辐射功率及色温示例。
- [4.5 Representing Spectral Distributions](https://www.pbr-book.org/4ed/Radiometry,_Spectra,_and_Color/Representing_Spectral_Distributions.html) 16 项（0–15）：波长范围、采样点、光谱辐亮度与方向和波长采样密度。
- [4.6 Color](https://www.pbr-book.org/4ed/Radiometry,_Spectra,_and_Color/Color.html) 125 项（0–124）：配色函数、XYZ、色度坐标、RGB、色域和光谱重建。各坐标和颜色空间转换依赖相应的基色、白点及约定。

以上合计 327 项仅为筛选出的行内 SVG 的视觉覆盖；不包括显示公式、图注、代码片段名或图片中的文字，也未独立证明公式或运行代码。下一断点为第 5.1 节同范围行内 SVG。

## 2026-12-21 第三章行内数学补读

按 DOM 顺序筛选不在 `div.displaymath`、`.legend` 和 `.fragmentname` 内的数学 SVG，并逐项目视。计数只适用于此次加载和筛选方式，不包括图注、片段名、显示公式或图片内文字。

- [3.1 Coordinate Systems](https://www.pbr-book.org/4ed/Geometry_and_Transformations/Coordinate_Systems.html) 31 项（0–30），[3.2 n-Tuple Base Classes](https://www.pbr-book.org/4ed/Geometry_and_Transformations/n-Tuple_Base_Classes.html) 2 项（0–1），[3.3 Vectors](https://www.pbr-book.org/4ed/Geometry_and_Transformations/Vectors.html) 63 项（0–62），[3.4 Points](https://www.pbr-book.org/4ed/Geometry_and_Transformations/Points.html) 4 项（0–3），[3.5 Normals](https://www.pbr-book.org/4ed/Geometry_and_Transformations/Normals.html) 0 项，[3.6 Rays](https://www.pbr-book.org/4ed/Geometry_and_Transformations/Rays.html) 8 项（0–7）。涉及坐标基、点与向量、点积叉积及射线，零长度归一和书中构造正交基的接近负 z 极点情形需特别处理。
- [3.7 Bounding Boxes](https://www.pbr-book.org/4ed/Geometry_and_Transformations/Bounding_Boxes.html) 8 项（0–7），[3.8 Spherical Geometry](https://www.pbr-book.org/4ed/Geometry_and_Transformations/Spherical_Geometry.html) 107 项（0–106），[3.9 Transformations](https://www.pbr-book.org/4ed/Geometry_and_Transformations/Transformations.html) 147 项（0–146），[3.10 Applying Transformations](https://www.pbr-book.org/4ed/Geometry_and_Transformations/Applying_Transformations.html) 49 项（0–48），[3.11 Interactions](https://www.pbr-book.org/4ed/Geometry_and_Transformations/Interactions.html) 16 项（0–15）。涵盖球面角、立体角、坐标映射、齐次坐标、旋转和逆转置法线；极点、退化框架、非零齐次分量及矩阵可逆性应保留。

以上筛选范围合计 435 个 SVG 已逐项视觉查看；图注、代码片段名及图片内符号仍不在此覆盖范围，也未独立证明或运行实现。下一断点第 4.1 节同范围行内 SVG。

## 2026-12-21 第二章行内数学补读

对下列页面，按 DOM 顺序筛选不在 `div.displaymath`、`.legend` 和 `.fragmentname` 内的数学 SVG，逐项目视；索引仅对本次加载和此筛选方式有效，不包含图注、代码片段名、独立显示式或图片内公式。

- [2.1 Monte Carlo: Basics](https://www.pbr-book.org/4ed/Monte_Carlo_Integration/Monte_Carlo_Basics.html)：88 项（索引 0–87），涵盖离散与连续概率、条件分布、累积分布、期望、样本密度、积分估计、方差和误差阶。均匀球面密度适用相应立体角测度；样本数与方差阶只是书中指定假设下的性质。
- [2.2 Improving Efficiency](https://www.pbr-book.org/4ed/Monte_Carlo_Integration/Improving_Efficiency.html)：137 项（0–136），涵盖分层样本、重要性密度、多重重要性采样权重与零密度条件、俄罗斯轮盘及分裂。高斯示例峰值和旁文数值不一致的既有疑点仍保留，未对照勘误。
- [2.3 Sampling Using the Inversion Method](https://www.pbr-book.org/4ed/Monte_Carlo_Integration/Sampling_Using_the_Inversion_Method.html)：45 项（0–44），包括离散权重、CDF 反查和线性密度的参数边界；零权重与退化参数须按实现处理。
- [2.4 Transforming between Distributions](https://www.pbr-book.org/4ed/Monte_Carlo_Integration/Transforming_between_Distributions.html)：76 项（0–75），包括变量变换、Jacobian、边缘与条件分布、双线性采样。先前记录的递减映射与 CDF 等式条件问题仍保留，不能只因函数一一对应就省略方向和退化点条件。

本次筛选范围共 346 个 SVG 已逐项目视，不代表图注、代码片段名、图片内数学或独立证明已完成；下一断点第 3.1 节同范围行内 SVG。

## 2026-12-21 第 1.2–1.3 节行内数学补读

在 [1.2 Photorealistic Rendering and the Ray-Tracing Algorithm](https://www.pbr-book.org/4ed/Introduction/Photorealistic_Rendering_and_the_Ray-Tracing_Algorithm.html) 中，按网页 DOM 顺序提取非 `div.displaymath`、非 `.legend`、非 `.fragmentname` 的数学 SVG，共 46 个（索引 0–45），逐项视觉查看，包括射线原点、方向与参数范围、隐式曲面、交点及法线、常见场景的复杂度记号、点光源强度与距离平方项、入射出射方向、BRDF/BSDF、辐亮度和介质透射率。复杂度仍只按书中常见情况理解，不是所有加速结构的最坏界。

在 [1.3 pbrt: System Overview](https://www.pbr-book.org/4ed/Introduction/pbrt_System_Overview.html) 同样筛选出 18 个 SVG（索引 0–17），逐项视觉查看：光谱辐亮度、波长、随机数区间、图像平面坐标、发射辐亮度、采样方向与散射函数以及均匀球面相关的 4π；随机游走单样本估计和有限深度条件沿用既有阅读记录。索引和数量仅指此次加载时采用的筛选方式，不包括公式显示块、图注、代码片段名或图片内数学，也不是对公式的独立证明。

1.2–1.3 在上述筛选范围的行内 SVG 已目视覆盖；图注、片段名及其他正文小节行内数学仍需核对。下一断点先查第 2.1 节按同样筛选范围的行内 SVG；不据此称全书数学核完。临时截图已删除。

## 2026-12-21 第 2.2 节独立式索引补核

重新逐一视觉读取 [2.2 Improving Efficiency](https://www.pbr-book.org/4ed/Monte_Carlo_Integration/Improving_Efficiency.html) 页面全部 26 个 `div.displaymath`（DOM 顺序索引 0–25），并用原页公式锚点和交叉引用对应书中编号：索引 6 为 2.12，13 为 2.13，15 为 2.14，17 为 2.15，18 为 2.16，23 为 2.17，24 为 2.18；其余 19 个为页面中的无编号独立显示式。此前记录没有逐一列出的索引 7 是一般重要性采样估计量，本轮已补看。

0–6 为分层估计与方差；7–12 为重要性密度及样例；13–19 为多重重要性采样、权重和密度修正；20–22 为俄罗斯轮盘；23–25 为分裂采样。比较分层方差须保留书中独立抽样及分配条件；各密度要覆盖相应非零贡献，权重要满足书中无偏条件。先前记录的高斯峰位置及分段密度数值与旁文不一致，仍待对照勘误；本轮未独立证明或运行示例。

该页独立显示式现有完整视觉阅读记录，不代表行内公式、图 2.1 裁切部位及其余章节数学均已逐项核完。下一断点应盘点并补核 1.2–1.3 行内公式，再按目录顺序继续，或优先复核已记录的公式疑点。

## 2026-12-21 目录其他页面及显示公式格式检查

- 用 Ego Lite 检查[序言](https://www.pbr-book.org/4ed/Preface.html)、[序言延伸阅读](https://www.pbr-book.org/4ed/Preface/Further_Reading.html)、[参考文献](https://www.pbr-book.org/4ed/References.html)、[片段索引](https://www.pbr-book.org/4ed/Index_of_Fragments.html)和[标识符索引](https://www.pbr-book.org/4ed/Index_of_Identifiers.html)，均无 `div.displaymath`。参考文献和片段索引中仍有 SVG，分别位于段落及链接，不把零计数当成没有数学符号。
- 根据[目录](https://www.pbr-book.org/4ed/contents.html)提取 89 个正文编号小节，通过浏览器读取每页 HTML，89 页均返回 200。未检测到 `script[type^=math/tex]` 中 mode=display、`math[display=block]`、`mjx-container[display=true]`、`.equation` 或 `.equationgroup`；对不在 `div.displaymath` 内且直接位于 DIV/TABLE 的 SVG 另行计数，215 个均在 `div.fragmentname` 中，主要是代码片段名称内的行内符号。此机械筛查不能证明所有其他排版形式均已识别或视觉读完；正文中普通段落、图片图注及片段名里的行内 SVG 仍有大量待核。
- 抽看 1.2、2.1、6.8、14.1 的浏览器 DOM，显示式采用 `div.displaymath`，其他 SVG 分布在段落、图注及代码片段名；仅属抽样，不是对全部非显示式逐项视觉阅读。
- 第 2.2 节此前记录列出部分独立式索引及所有编号式，但尚未逐一建立编号式与 DOM 索引的对应关系；不能仅据此证明该页每个独立式均已视觉阅读。下一断点先按 2.2 页完整 DOM 顺序重新核对未明确覆盖的独立式，再继续核查正文行内数学和此前标注的公式疑点；无全书公式完成声明。

## 2026-12-21 章节首页及附页独立公式检查

按[第四版官网目录](https://www.pbr-book.org/4ed/contents.html)，逐页检查第 1–16 章和附录 A–C 的章节首页、Further Reading 和目录中实际列出的 Exercises：第 16 章目录没有 Exercises 链接，未将其算作已检查页面。计数以网页 `div.displaymath` 为准；除第六章练习页外，上述检查页均未发现该格式的独立显示式。

[第六章 Exercises](https://www.pbr-book.org/4ed/Shapes/Exercises.html) 的 4 式（索引 0–3）已视觉查看：一般二次曲面方程、齐次坐标矩阵表达和坐标变换下的矩阵变换；涉及矩阵逆时变换须可逆。本轮只读取式子，没有完成练习或独立验证推导。

本次范围不包含序言 Further Reading、索引、目录之外的补充及全部行内数学；也不能因未发现某一 DOM 格式就排除其他排版形式的公式。下一断点先检查序言及目录中的其他非小节页面，再核实已有正文小节是否遗漏非 `div.displaymath` 的显示公式；不据此声明全书公式已核完。

## 2026-12-21 附录 C 独立公式检查

已逐页检查 [C.1 Tokenizing and Parsing](https://www.pbr-book.org/4ed/Processing_the_Scene_Description/Tokenizing_and_Parsing.html)、[C.2 Managing the Scene Description](https://www.pbr-book.org/4ed/Processing_the_Scene_Description/Managing_the_Scene_Description.html)、[C.3 BasicScene and Final Object Creation](https://www.pbr-book.org/4ed/Processing_the_Scene_Description/BasicScene_and_Final_Object_Creation.html) 和 [C.4 Adding New Object Implementations](https://www.pbr-book.org/4ed/Processing_the_Scene_Description/Adding_New_Object_Implementations.html) 的 `div.displaymath`，四页均为零。该检查不能证明页面没有行内公式、代码或其他形式的数学；本轮未逐项复核它们。

官网目录除正文小节和附录小节，还列各章首页、Further Reading、Exercises 及索引；这些页面的独立显示式没有由以上小节计数覆盖。下一断点为逐页检查目录中的章节首页、延伸阅读和练习，先从第一章首页开始。其他在线补充或目录外页面的覆盖仍待确认，不称全书公式核完。

## 2026-12-21 附录 B 独立公式补读

按网页 `div.displaymath` 零起编号；只代表视觉查看独立显示式，不代表已逐项核对行内公式、独立推导或运行代码。

- [B.1 System Startup, Cleanup, and Options](https://www.pbr-book.org/4ed/Utilities/System_Startup,_Cleanup,_and_Options.html)、[B.3 User Interaction](https://www.pbr-book.org/4ed/Utilities/User_Interaction.html)、[B.4 Containers and Memory Management](https://www.pbr-book.org/4ed/Utilities/Containers_and_Memory_Management.html) 和 [B.7 Statistics](https://www.pbr-book.org/4ed/Utilities/Statistics.html) 均未发现此类独立显示式；这不表示没有行内数学或代码。
- [B.2 Mathematical Infrastructure](https://www.pbr-book.org/4ed/Utilities/Mathematical_Infrastructure.html)：16 式（0–15），涉及多项式求值、函数、稳定求二次方程、在线均值与方差、Bézier 和区间算术；根式实数条件、退化分母和有向舍入须保留。视觉发现第 7 式方差表达中均值平方项似缺样本数因子，第 11 式末项下标及第 15 式区间上界也有疑点，尚未核对勘误或全部上下文，不将疑似写法直接用于结论。
- [B.5 Images](https://www.pbr-book.org/4ed/Utilities/Images.html)：2 式（0–1），为 sRGB 编码及逆变换的分段表达，阈值和线性段不能简化成单一幂函数。
- [B.6 Parallelism](https://www.pbr-book.org/4ed/Utilities/Parallelism.html)：1 式，为串行比例与并行部分对应的理想加速比；未计调度、通信等额外开销，不代表实际性能保证。

附录 B 独立显示式按以上范围已查看；行内公式、图示及代码仍未逐项核完。下一断点附录 C.1，之后还需检查在线补充的独立公式。

## 2026-12-21 附录 A 独立公式补读

按网页 `div.displaymath` 零起编号；以下仅为视觉查看独立显示式，不代表行内公式、代码执行或推导已逐项核验。

- [A.1 The Alias Method](https://www.pbr-book.org/4ed/Sampling_Algorithms/The_Alias_Method.html) 未发现此类独立显示式，不表示没有行内数学或算法代码。
- [A.2 Reservoir Sampling](https://www.pbr-book.org/4ed/Sampling_Algorithms/Reservoir_Sampling.html)：1 个独立算法框，展示对顺序输入以递减替换概率保留一个样本；均匀性依随机选择正确执行，空输入没有结果。
- [A.3 The Rejection Method](https://www.pbr-book.org/4ed/Sampling_Algorithms/The_Rejection_Method.html)：1 个独立算法框；提议分布须覆盖目标非零区域，上界常数须有效，接受率可很低。
- [A.4 Sampling 1D Functions](https://www.pbr-book.org/4ed/Sampling_Algorithms/Sampling_1D_Functions.html)：20 式（0–19），涵盖指数及高斯分布的反变换、logistic 与区间截断、分段常数分布与累计概率。参数及归一化常数需有效，逆函数端点与零概率区间需处理。页面 smoothstep 段的第 15 式累计函数含区间长度分母；与前式密度直接按变量替换积分时是否多了该分母尚需核对正文约定及勘误，暂不照搬。
- [A.5 Sampling Multidimensional Functions](https://www.pbr-book.org/4ed/Sampling_Algorithms/Sampling_Multidimensional_Functions.html)：23 式（0–22），包括圆盘、球面、余弦半球及球冠采样，二维分布的边缘与条件密度和累计表。注意面积与立体角测度转换、中心或极点退化、归一化及条件密度分母为零等情形。

附录 A 的独立显示式按以上范围已查看，行内数学、图示及代码尚未逐项核完；下一断点为附录 B.1 独立显示式。其他附录和在线补充仍待查。

## 2026-12-21 第十六章独立公式补读

按页面 `div.displaymath` 零起编号，仅代表视觉查看独立显示式；本轮未逐项核行内数学、独立证明或运行代码。

- [16.1 pbrt over the Years](https://www.pbr-book.org/4ed/Retrospective_and_the_Future/pbrt_over_the_Years.html)、[16.2 Design Alternatives](https://www.pbr-book.org/4ed/Retrospective_and_the_Future/Design_Alternatives.html)、[16.4 The Future](https://www.pbr-book.org/4ed/Retrospective_and_the_Future/The_Future.html) 和 [16.5 Conclusion](https://www.pbr-book.org/4ed/Retrospective_and_the_Future/Conclusion.html) 均未发现此类独立显示式，不等于无行内数学或代码。
- [16.3 Emerging Topics](https://www.pbr-book.org/4ed/Retrospective_and_the_Future/Emerging_Topics.html) 的 4 式（0–3）已视觉查看：渲染参数优化、梯度更新、链式法则及积分与微分交换。收敛、可微性和积分交换需满足各自条件，遮挡等不连续不能直接忽略。第 1 式写负梯度更新，第 2 式列梯度乘积后却写加号更新，是否采用不同符号约定或存在笔误尚未核实，不作确定结论。

第十六章所检查格式的独立显示式已覆盖；行内公式与图示细节仍待核。下一断点为在线目录附录 A.1 独立显示式，之后还有其他附录与在线补充，不能据此声称全书数学已核完。

## 2026-12-21 第十五章独立公式检查

本轮检查网页的 `div.displaymath` 元素：[15.1 Mapping Path Tracing to the GPU](https://www.pbr-book.org/4ed/Wavefront_Rendering_on_GPUs/Mapping_Path_Tracing_to_the_GPU.html)、[15.2 Implementation Foundations](https://www.pbr-book.org/4ed/Wavefront_Rendering_on_GPUs/Implementation_Foundations.html)、[15.3 Path Tracer Implementation](https://www.pbr-book.org/4ed/Wavefront_Rendering_on_GPUs/Path_Tracer_Implementation.html) 均未发现该类独立显示式。这一检查不表示页面无行内数学、代码或其他形式的公式；本轮没有逐项视觉核对这些内容，也未执行 GPU 实现。下一断点为第十六章独立公式。

## 2026-12-21 第十四章独立公式补读

按各页 `div.displaymath` 零起编号；仅视觉查看独立显示式，未逐项核验行内数学、独立证明或代码执行。

- [14.1 The Equation of Transfer](https://www.pbr-book.org/4ed/Light_Transport_II_Volume_Rendering/The_Equation_of_Transfer.html)：37 式（0–36），包括辐射传输的消光与源项、有限路径边界项、空碰撞重写、分段主控消光及含表面、介质和空碰撞的路径测度与估计。主控消光须覆盖目标消光，概率密度和各事件选择权重须按对应测度使用并有效；未独立证明整套推导。
- [14.2 Volume Scattering Integrators](https://www.pbr-book.org/4ed/Light_Transport_II_Volume_Rendering/Volume_Scattering_Integrators.html)：17 式（0–16），包括光谱通道抽样与重加权、空碰撞路径概率、比例跟踪、光源与路径采样的多重重要性权重及体积发射估计；概率须覆盖贡献，不能把某一种通道的密度误用作所有波长的密度。
- [14.3 Scattering from Layered Materials](https://www.pbr-book.org/4ed/Light_Transport_II_Volume_Rendering/Scattering_from_Layered_Materials.html)：13 式（0–12），涉及平面分层介质透射率、边界散射、体散射、距离采样及多次内部散射；均匀介质指数式只适用于对应假设，掠射角和退化概率需要特别处理。

第十四章独立显示式已按上述范围查看；行内公式、图示细节及数值实验仍不包含在本轮。下一断点为第十五章独立公式。

## 2026-12-21 第十三章独立公式补读

按各页 `div.displaymath` 零起编号；仅视觉查看独立显示式，不代表行内数学、独立证明或代码运行均已核验。

- [13.1 The Light Transport Equation](https://www.pbr-book.org/4ed/Light_Transport_I_Surface_Reflection/The_Light_Transport_Equation.html)：25 式（0–24），包括表面散射方程、简化封闭环境中的几何级数、面积测度下的可见性和几何项、路径展开与不同发光及散射分量的分解。简化级数求和依反射率和收敛条件，不能将封闭环境特例当作任意场景通式。
- [13.2 Path Tracing](https://www.pbr-book.org/4ed/Light_Transport_I_Surface_Reflection/Path_Tracing.html)：8 式（0–7），包括路径贡献、按存活概率修正的俄罗斯轮盘、按面积选择光源和方向到面积概率密度变换。概率分母需非零且覆盖相应贡献；固定最大深度截断与按存活概率补偿不是同一件事。
- [13.3 A Simple Path Tracer](https://www.pbr-book.org/4ed/Light_Transport_I_Surface_Reflection/A_Simple_Path_Tracer.html)：2 式（0–1），包括路径吞吐量及含光源选择概率、方向密度和可见性的直接光估计。
- [13.4 A Better Path Tracer](https://www.pbr-book.org/4ed/Light_Transport_I_Surface_Reflection/A_Better_Path_Tracer.html)：2 式（0–1），对比单一方向采样与结合光源和 BSDF 样本的多重重要性采样；权重及概率密度必须与实际采样技术和测度一致，不能保证对每个场景均更优。

本章独立显示式按以上范围已看；行内数学、图示小字、实现运行与独立证明仍不在本轮。下一断点第十四章独立公式。

## 2026-12-21 第十二章独立公式补读

按各页 `div.displaymath` 零起编号；仅视觉查看独立显示式，未逐项核对行内公式、独立证明或运行代码。

- [12.1 Light Interface](https://www.pbr-book.org/4ed/Light_Sources/Light_Interface.html) 和 [12.4 Area Lights](https://www.pbr-book.org/4ed/Light_Sources/Area_Lights.html) 页面未发现独立显示式，不等于无行内数学或代码。
- [12.2 Point Lights](https://www.pbr-book.org/4ed/Light_Sources/Point_Lights.html)：4 式（0–3），包括各向同性点光源的球面积分、聚光角域内强度渐变积分及方向到面积变量变换。4πI 只适用于方向强度恒定，不能推广至聚光灯。
- [12.3 Distant Lights](https://www.pbr-book.org/4ed/Light_Sources/Distant_Lights.html)：1 式，以方向冲激表示理想远处方向光；冲激需按分布和所选测度理解。
- [12.5 Infinite Area Lights](https://www.pbr-book.org/4ed/Light_Sources/Infinite_Area_Lights.html)：4 式（0–3），包括环境光散射积分、恒定环境光特例、方向到二维坐标映射及 Jacobian；映射的坐标奇异、边界和密度变换须按具体方向约定处理。
- [12.6 Light Sampling](https://www.pbr-book.org/4ed/Light_Sources/Light_Sampling.html)：3 式（0–2），包括以选择概率加权估计多灯求和、角度界和方向积分；抽样概率必须覆盖有贡献的灯光，启发式不是所有场景的最优保证。

本章独立显示式已按以上范围查看；行内公式、图示细节、代码运行及独立证明不包含在本轮。下一断点第十三章独立公式。

## 2026-12-21 第十一章独立公式补读

按各页 `div.displaymath` 零起编号；只代表视觉查看独立显示式，未逐项核验行内数学、独立推导或代码运行。

- [11.1 Volume Scattering Processes](https://www.pbr-book.org/4ed/Volume_Scattering/Volume_Scattering_Processes.html)：9 式（0–8），包括吸收与射出、离开光束的散射、消光系数、反照率、相函数归一和源函数；总消光系数为零时相关比值需另行处理。
- [11.2 Transmittance](https://www.pbr-book.org/4ed/Volume_Scattering/Transmittance.html)：20 式（0–19），包括光学厚度及均匀介质指数衰减、分段透射率、非均匀介质的空碰撞和比例跟踪估计。抽样主控消光须覆盖真实消光且相关概率与除数有效；书中单次随机估计再直接取指数的表达不能误称必然无偏。
- [11.3 Phase Functions](https://www.pbr-book.org/4ed/Volume_Scattering/Phase_Functions.html)：5 式（0–4），包括各向同性与 Henyey–Greenstein 相函数、平均方向参数、混合与反变换采样；g 接近零时采样公式应避免直接除以零，角度符号取决于书中方向约定。
- [11.4 Media](https://www.pbr-book.org/4ed/Volume_Scattering/Media.html) 页面未发现独立显示式，不代表没有行内表达或代码。

第十一章上述独立显示式已视觉查看；本轮未逐项核行内数学或图示细节。下一断点第十二章独立公式。

## 2026-12-21 第十章独立公式补读

按各页 `div.displaymath` 零起编号，本轮只视觉查看独立显示式；未逐项核验行内数学、代码执行或独立推导。

- [10.1 Texture Sampling and Antialiasing](https://www.pbr-book.org/4ed/Textures_and_Materials/Texture_Sampling_and_Antialiasing.html)：27 式（0–26），涵盖坐标映射、像素微分、局部线性近似与最小二乘、反射及折射光线微分、重建与盒滤波。矩阵求逆需满秩，射线近平行或折射临界角附近需处理退化；局部线性不保证覆盖大范围不连续。
- [10.2 Texture Coordinate Generation](https://www.pbr-book.org/4ed/Textures_and_Materials/Texture_Coordinate_Generation.html)：7 式（0–6），包括纹理映射的链式法则、球面与圆柱坐标及平面投影；球极点、原点与角度分支附近需处理奇异或不连续情况。
- [10.3 Texture Interface and Basic Textures](https://www.pbr-book.org/4ed/Textures_and_Materials/Texture_Interface_and_Basic_Textures.html) 页面未发现独立显示式，不表示没有行内公式或代码。
- [10.4 Image Texture](https://www.pbr-book.org/4ed/Textures_and_Materials/Image_Texture.html)：5 式（0–4），包括 mip 层级尺度、椭圆加权范围及归一滤波；椭圆退化、归一权重和为零等边界不能忽略。
- [10.5 Material Interface and Implementations](https://www.pbr-book.org/4ed/Textures_and_Materials/Material_Interface_and_Implementations.html)：4 式（0–3），以位移函数和法线描述扰动点、其切线导数及有限差分近似；差分步长应非零，近似依赖局部变化与步长。

本章独立显示式按以上范围视觉看过，未因此声称图示小字、行内表达和代码运行均已验证。下一断点为第十一章独立公式。

## 2026-12-21 第九章独立公式补读

下列索引按网页 `div.displaymath` 零起编号，仅代表视觉查看独立显示式，不代表行内数学逐项核验、独立证明或代码运行。

- [9.1 BSDF Representation](https://www.pbr-book.org/4ed/Reflection_Models/BSDF_Representation.html)：5 式（0–4），包括方向采样的蒙特卡洛权重、狄拉克冲激性质和理想镜面项的形式化约消；冲激应按分布及所采用的采样测度理解，不能作为普通数值随意相除。
- [9.2 Diffuse Reflection](https://www.pbr-book.org/4ed/Reflection_Models/Diffuse_Reflection.html)：1 式，Lambert 反射函数的半球余弦积分得到反射率，物理范围依材料参数约束。
- [9.3 Specular Reflection and Transmission](https://www.pbr-book.org/4ed/Reflection_Models/Specular_Reflection_and_Transmission.html)：14 式（0–13），包括反射方向、Snell 定律、折射向量、偏振分量 Fresnel 反射率与复指数；全反射时实数折射方向不存在，方向和折射率比例须按书中约定。
- [9.4 Conductor BRDF](https://www.pbr-book.org/4ed/Reflection_Models/Conductor_BRDF.html)：5 式（0–4），以冲激表示理想镜面反射并推导积分中的余弦因子；不能把理想镜面项当普通连续密度。
- [9.5 Dielectric BSDF](https://www.pbr-book.org/4ed/Reflection_Models/Dielectric_BSDF.html)：11 式（0–10），包括薄介质多次反射的级数、折射导致的立体角变化和辐亮度折射率平方因子、正向与伴随输运关系；级数求和依收敛及模型假设。
- [9.6 Roughness Using Microfacet Theory](https://www.pbr-book.org/4ed/Reflection_Models/Roughness_Using_Microfacet_Theory.html)：24 式（0–23），涵盖法线分布归一化、遮蔽与阴影、可见法线采样、变量变换及微表面 BRDF；掠射角和退化粗糙度需注意分母及限制。
- [9.7 Rough Dielectric BSDF](https://www.pbr-book.org/4ed/Reflection_Models/Rough_Dielectric_BSDF.html)：8 式（0–7），涵盖折射半程向量、变换 Jacobian、采样密度及粗糙透射模型；区分相对折射率方向、全反射与退化分母，未独立证明推导。
- [9.8 Measured BSDFs](https://www.pbr-book.org/4ed/Reflection_Models/Measured_BSDFs.html)：10 式（0–9），涉及测量值参数化、采样重加权和可见微表面分布估计；离散测量不等于任意方向的无误差真实值。
- [9.9 Scattering from Hair](https://www.pbr-book.org/4ed/Reflection_Models/Scattering_from_Hair.html)：12 式（0–11），按路径阶数分解散射、纵向及方位项、吸收、内部反射级数和截断尾项；级数收敛、角度和模型参数条件应保留。

第九章上述 90 个独立显示式均已视觉查看；本轮未逐项核行内公式、图表小字或执行代码。下一断点为第十章独立公式。

## 2026-12-21 第八章独立公式补读

按各页 `div.displaymath` 的零起始顺序计数；仅为独立公式视觉阅读，未逐项核对行内数学、独立推导或运行代码。

- [8.1 Sampling Theory](https://www.pbr-book.org/4ed/Sampling_and_Reconstruction/Sampling_Theory.html)：23 式（0–22），包括傅里叶变换、冲激梳、卷积重建、频域乘积与卷积、理想低通和 sinc、采样功率谱。理想无损重建依带限和采样条件，不能保证任意图像信号无混叠。
- [8.2 Sampling and Integration](https://www.pbr-book.org/4ed/Sampling_and_Reconstruction/Sampling_and_Integration.html)：19 式（0–18），覆盖傅里叶表示、采样与积分误差、功率谱、差异度及积分误差界；差异度的渐近量级和误差界依维度、样本构造和函数变差等条件，不能当成任意有限问题的实际误差保证。
- [8.3 Sampling Interface](https://www.pbr-book.org/4ed/Sampling_and_Reconstruction/Sampling_Interface.html) 和 [8.4 Independent Sampler](https://www.pbr-book.org/4ed/Sampling_and_Reconstruction/Independent_Sampler.html) 页面均未发现独立显示式；行内表达和代码不包括在此计数。
- [8.5 Stratified Sampler](https://www.pbr-book.org/4ed/Sampling_and_Reconstruction/Stratified_Sampler.html)：1 式，涉及分层采样误差渐近界；该界依其理论假设，不代表所有场景必优。
- [8.6 Halton Sampler](https://www.pbr-book.org/4ed/Sampling_and_Reconstruction/Halton_Sampler.html)：11 式（0–10），涉及基数展开、反向数字映射、不同进制组成的序列、打乱与差异度，以及像素索引关系；渐近界不直接给出任意单幅图的误差。
- [8.7 Sobol’ Samplers](https://www.pbr-book.org/4ed/Sampling_and_Reconstruction/Sobol_Samplers.html)：10 式（0–9），包括数字展开、生成矩阵及数字区间、相关逆矩阵表达；后者须相应矩阵可逆，未独立验证实现。
- [8.8 Image Reconstruction](https://www.pbr-book.org/4ed/Sampling_and_Reconstruction/Image_Reconstruction.html)：5 式（0–4），包括高斯及截断滤波、误差函数表达、分段三次核和窗口 sinc；滤波核的支撑区间和参数应保留。页面第 2 式将高斯不定积分写为正的 erf((μ−x)/(√2σ))/2；若采用通常 erf 定义，对 x 求导符号相反，疑似符号笔误，未核作者勘误，不将该式照搬成结论。

本章独立显示式按上述范围已视觉查看，行内数学、图示小字、公式独立证明和代码运行仍未完成；下一断点第九章独立公式。

## 2026-12-21 第七章独立公式补读

以各页 `div.displaymath` 为独立公式计数；此轮不代表行内数学逐项核验、证明或代码运行。

- [7.1 Primitive Interface and Geometric Primitives](https://www.pbr-book.org/4ed/Primitives_and_Intersection_Acceleration/Primitive_Interface_and_Geometric_Primitives.html) 和 [7.2 Aggregates](https://www.pbr-book.org/4ed/Primitives_and_Intersection_Acceleration/Aggregates.html) 均未发现独立显示式；这不表示页面没有行内符号或代码。
- [7.3 Bounding Volume Hierarchies](https://www.pbr-book.org/4ed/Primitives_and_Intersection_Acceleration/Bounding_Volume_Hierarchies.html) 的 4 式（索引 0–3）已逐一视觉阅读：线性扫描求交成本之和、遍历成本与子节点求交概率加权成本、表面积比形式的条件概率、Morton 编码中坐标位交错。表面积比基于文中随机射线等假设，是建树启发式而非对任意射线分布的实际性能保证。此前图示记录包含 7.12 色条小字未核，本轮未重新逐图核读。

第七章网页独立显示式已按以上范围查看；行内数学、图中文字及代码执行不包含在本轮。下一断点是第八章的独立公式。

## 2026-12-21 第六章独立公式补读

按各网页 `div.displaymath` 的零起始顺序计数；以下仅为独立公式视觉阅读，不等于行内数学、完整推导或代码执行验证。

- [6.1 基本形状接口](https://www.pbr-book.org/4ed/Shapes/Basic_Shape_Interface.html)：5 式（0–4）；射线与平面求交、轴对齐平面例及逆变换保持射线参数，分母为零的平行情形需另行处理。
- [6.2 球体](https://www.pbr-book.org/4ed/Shapes/Spheres.html)：27 式（0–26）；参数化、射线与球二次方程、曲面与法线导数、部分球面面积以及立体角采样关系；极点、退化参数和观察点在球内等条件需按实现区分。
- [6.3 圆柱体](https://www.pbr-book.org/4ed/Shapes/Cylinders.html)：6 式（0–5）；圆柱参数、侧面求交及曲面一阶、二阶导数，截断还需检查高度和角度。
- [6.4 圆盘](https://www.pbr-book.org/4ed/Shapes/Disks.html)：4 式（0–3）；环形扇区参数与面积、射线和平面相交，平行时除数为零须另行处理。
- [6.5 三角网格](https://www.pbr-book.org/4ed/Shapes/Triangle_Meshes.html)：37 式（0–36）；在封闭三角流形等前提下的顶点边面关系、射线坐标变换、边函数和重心坐标、纹理参数导数、面积及球面三角形采样。退化三角形、奇异 UV 及近零分母需要特别处理；未独立证明球面三角形推导。
- [6.6 双线性曲面](https://www.pbr-book.org/4ed/Shapes/Bilinear_Patches.html)：9 式（0–8）；双线性插值、面积积分、相交及链式法则；射线与生成线平行等退化情形不能直接除以零。
- [6.7 曲线](https://www.pbr-book.org/4ed/Shapes/Curves.html)：7 式（0–6）；三次 Bézier 表达、二维边测试及投影参数；端点重合时有关长度分母退化。
- [6.8 舍入误差](https://www.pbr-book.org/4ed/Shapes/Managing_Rounding_Error.html)：2026-12-21 续读时按页面显示顺序分四批视觉查看 72 个独立显示式（索引 0–71）。0–10 涵盖二进制单精度编码、规格化和次正规数、浮点运算与融合乘加；11–30 讨论相对及绝对误差、运算顺序、误差累积与 γ_n 界；31–44 把误差界用于平面与球面求交、交点计算；45–60 涉及三角形插值、双线性插值和坐标变换误差；61–71 将误差投影到法线方向并估计三角形求交误差。相对误差分母为零、舍入模型在溢出或次正规数附近的适用范围、γ_n 的 nε 小于 1 等条件应单独留意，不能把这些界当作任意计算都有效。仅视觉阅读书中显示式，未独立推导逐式证明或运行代码；行内公式及图示本轮未重新逐项核验。下一断点为第七章独立显示式。

## 2026-12-21 第五章独立公式补读

逐页以 `div.displaymath` 的零起始顺序计数；范围仅限独立显示式，非逐项核对行内数学或运行代码。

- [5.1 Camera Interface](https://www.pbr-book.org/4ed/Cameras_and_Film/Camera_Interface.html) 未发现独立显示式；页面中的行内 SVG 不在此计数内。
- [5.2 Projective Camera Models](https://www.pbr-book.org/4ed/Cameras_and_Film/Projective_Camera_Models.html) 的 8 式（0–7）已逐一视觉阅读：透视投影坐标及齐次矩阵；按本书符号约定的薄透镜物距与像距关系；由相似三角形得到弥散圆直径与失焦位置关系；求焦平面交点时用光线方向的 z 分量。须注意透视除法、透镜与焦平面求交各自分母不能为零，焦距与近远裁剪面在不同公式中符号含义不同，不可混同。最初截图超时，换至其他页后重开本页成功查看。
- [5.3 Spherical Camera](https://www.pbr-book.org/4ed/Cameras_and_Film/Spherical_Camera.html) 未发现独立显示式；页面 14 个 SVG 中的行内表达未逐项核验。
- [5.4 Film and Imaging](https://www.pbr-book.org/4ed/Cameras_and_Film/Film_and_Imaging.html) 的 16 式（0–15）已逐一视觉阅读：照度经孔径面积、曝光时间和像素面积积分得到信号，简化的余弦四次方关系依书中几何假设；传感器光谱响应与校准矩阵、波长重要性采样；像素滤波积分及均匀抽样、按滤波器采样和归一加权近似。采样密度须覆盖所需区域，归一形式分母不能为零；带负瓣的滤波器须按书中符号和权重处理，不能把所有权重当正数。

第五章网页独立显示式已按上述范围核看；行内表达、独立证明及图 5 章细节未在本轮重新逐项核验。下一断点为第六章独立显示式。

## 2026-12-21 第四章公式续读

以下索引为各页面 `div.displaymath` 自零开始的顺序；只代表视觉读过独立显示式，不代表行内数学、独立推导或代码运行验证。

- [4.3 Surface Reflection](https://www.pbr-book.org/4ed/Radiometry,_Spectra,_and_Color/Surface_Reflection.html)：10 式（0–9）逐一视觉阅读。入射辐亮度经余弦与立体角得到照度微分；BRDF 是出射辐亮度微分与入射照度微分之比，能量守恒约束为半球积分，不要求 BRDF 每个数值小于 1；半球—方向及半球—半球反射率分别涉及单重和双重积分。BSDF 覆盖反射与透射，BSSRDF 则允许入射点与出射点不同并对面积及方向积分。
- [4.4 Light Emission](https://www.pbr-book.org/4ed/Radiometry,_Spectra,_and_Color/Light_Emission.html)：5 式（0–4）逐一视觉阅读。包含光源输入能量与按视觉效率加权输出的比值、Planck 黑体光谱、书中以反射率修正发射的关系、Stefan–Boltzmann 四次方与 Wien 峰值位移。黑体公式不等于任意光源光谱；非黑体修正需热平衡及适当材料条件，不能忽略可能的透射。
- [4.5 Representing Spectral Distributions](https://www.pbr-book.org/4ed/Radiometry,_Spectra,_and_Color/Representing_Spectral_Distributions.html)：2 式（0–1）逐一视觉阅读。对波长与方向积分求照度，并用样本的方向及波长概率密度加权近似；该乘积分母对应书中所示采样关系，不能忽略支持范围或未经说明地推广至任意相关抽样。
- [4.6 Color](https://www.pbr-book.org/4ed/Radiometry,_Spectra,_and_Color/Color.html)：16 式（0–15）逐一视觉阅读。包含光谱与匹配函数积分、XYZ 归一化和采样估计、色度坐标、RGB 与 XYZ 的线性转换和白点系数、逐通道乘法例子、sigmoid 光谱拟合及其优化目标。色度归一化要分母非零；末尾用主通道作除数的坐标式也不能用于主通道为零的情形，须按实现边界处理。图示依此前记录已看，本轮未重新逐图核验或复算图 4.31 色条。

截至本轮，4.1–4.6 各页独立显示式均有视觉阅读记录；并非第四章全部行内数学已核完。下一断点为第五章网页独立显示式，结合已有图文记录逐节续读。未改共享指南；浏览器截图仅临时使用后删除。

- 榜单理事总榜本地快照第 317，作品 OL15943909W，本地年份 2004 对应作品初版信息，不可写成第四版出版年。Open Library 搜索索引显示其第四版 ISBN 9780262048026 属于该 work；未成功直接打开 OL 元数据页核实全部版次。本次选择作者官网 [第四版](https://www.pbr-book.org/4ed/contents.html)，作者列 Matt Pharr、Wenzel Jakob、Greg Humphreys，官网说明第四版 2023，且从 2023-11-01 起全文在线免费。作品级匹配，不声称逐字等同 2004 首版。
- 著作权边界：作者前言说明文字 CC BY-NC-ND 4.0、图示 CC BY-NC-SA 4.0；“可免费阅读”不自动等于允许商业改写或发布。该任务目前只读并记录，不改生产数据；后续任何导读发布需按实际用途与许可独立核实。
- Ego Lite Task Space 372 在线阅读，未下载源书。预期覆盖官网目录各章、进一步阅读、练习与附录；代码分块、公式 SVG 标题和图示需分别核对。网页正文 innerText 会省略 SVG 数学内容，不能单凭文字提取称整章完整。尚未运行 pbrt 或验证性能。
- 前言：已连续读完正文、前言、各版变化、致谢、在线版版权、场景素材及封面说明（`body.innerText` 长度 39,800，顺序分段 0–10000、10000–20000、20000–30000、30000–末尾）。第四版将 Monte Carlo 与路径追踪提前，采用波长光谱而非 RGB 进行光照计算，改进体积、反射和多光源采样，并加入 GPU；GPU 加速倍数只是作者所述，不作普遍保证。作者强调完整性、示例性与物理基础之间取舍，效率与可读性也需权衡；代码以文艺编程把说明和实现相邻展示。
- 第一章：已读章首页与 1.1 全部可见文字、代码片段。1.1 以 InitGlobals 分离具名片段说明文档编织与源码展开，片段可追加并按阅读逻辑而非编译顺序组织；完整图 1.1 尚未视觉核对。
- 1.2：已连续阅读文字 0–9000、9000–18000、18000–27247，并读取 5 个显示公式及内联数学 SVG 的可访问标题。内容包括针孔相机、最先射线交点、球面二次方程、加速结构、点光源的距离平方与余弦衰减、遮挡阴影射线、BRDF/BSDF/BSSRDF、镜面和折射间接传输、渲染方程及参与介质。O(m log n) 是文中对常见情况的描述而非对任意场景和加速结构的最坏情况保证。图 1.2–1.12 未逐项视觉核验；MathJax SVG 可访问标题的变量下标有缺失，不等于逐字核对完整公式。1.3 起尚未读；第一章未完成。
- 1.3：已连续读取全部可见文字与代码片段，0–9000、9000–18000、18000–27000、27000–36000、36000–45000、45000–53260，并读取 20 个数学 SVG 标题；图 1.13–1.20 尚未视觉核验。系统以 14 个关键接口组织，第 4 版以标签分派取代过去的虚函数机制以适配 CPU/GPU；场景解析、实例创建、渲染分三阶段，CPU 和 wavefront 的数据流不同。ImageTileIntegrator 分波次、分块并行采样，线程各持 sampler/scratch buffer；RayIntegrator 采样波长、相机射线与 film，差分射线帮助纹理抗锯齿。RandomWalkIntegrator 从相机递归均匀抽样球面方向，用 1/(4π) 的密度权重估计；设最大深度以终止。小面光源难以命中，理想点光源/完美镜面方向的命中概率为零，因此基础实现可能输出黑色或噪声很大；该实现忽略参与介质。未运行代码，图片与 SVG 下标仍待视觉复查，不能把无偏积分估计推广成有固定最大深度的完整路径解无偏。
- 1.4–1.6：已读 1.4 全部可见文字、1.5 全部可见文字及文中代码（网页加载后长度 21,081，按 0–6000、6000–13000、13000–末尾补齐），1.6 全文（15,847，按 0–8500、8500–末尾），以及前言 Further Reading、第一章 Further Reading 与练习。1.4 指出第四版印刷本 16 章、在线版另有相机、kd-tree 与双向光传输等补充，不能以印刷目录代替在线全部范围。1.5 明确书中省略部分重复实现、解析细节及第三方库；`pstd`、allocator、tagged pointer 与 CPU/GPU 共享、数据访问和调试取舍，低层可变对象与 sampler 非线程安全，线程本地实例避免共享修改。未运行代码或自行证明线程安全。1.6 从 Whitted、Cook–Torrance、Kajiya 到 Veach 的多重重要性采样及工业渲染发展；Blinn 定律是经验观察，不是硬性规律。书中部分生产性能与市场观点反映作者及写作时点。
- 范围更正：第一章各文本子页、补充阅读和练习的可见文字已读；1.2 与 1.3 的公式 SVG 标题已读，但图 1.1–1.22 尚未逐项视觉核验，1.5 和 1.6 各页的 SVG 数学符号标题已读，故第一章仍不能标记图文完整。图 1.11、1.20 等可能由交互组件显示，需连同图片元素和具体公式检查。源代码书中有意省略的部分尚未阅读，不能声称读了整个源代码仓库。

### 图像补核与第 2 章开始

- 第 1 章的 19 张静态图已在 Ego Lite 逐张查看，包括针孔成像与相机反向光线、点光源几何与平方反比、遮挡、半球方向、皮肤次表面散射、体积爆炸、雪夜树木/冰洞/棉花糖/王冠示例、射线运行时间分布与积分器数据流，以及影视渲染实例。图 1.11、1.19、1.20 的交互比较仍待查看；这不等于完整图文核验。
- 第 2 章首页与 2.1 完整正文（动态加载后 13,946 字符）及其 MathJax 可访问公式标题已读。多维、不连续渲染积分难以用低维光滑问题的常规求积直接高效解决；独立样本 Monte Carlo 一般标准误差按样本数平方根下降，维度不改变这个指数，但方差常数与问题和采样分布有关，不能理解为高维问题没有代价。
- 2.1 区分 PMF/PDF、独立及条件概率、CDF 和期望。一般重要性采样估计是 f(X)/p(X) 的样本平均，要求被积函数非零处 PDF 非零；球面均匀方向 PDF 为 1/(4π)。方差对于独立样本平均按 1/n 降低，效率同时取决于单次成本。偏差和方差共同构成 MSE；样本方差采用 n−1 修正，但罕见极端事件未被采到时，样本方差仍可能严重低估真实方差。读了公式的可访问标题，但复杂排版的视觉核验仍待补充。
- 2.2 已读全部正文与展示的 BalanceHeuristic / PowerHeuristic 代码（19,766 字符，图像和公式视觉核验待补）：按域体积成比例分配的分层采样在文中假设下不会增加方差，但完整高维网格样本量随维度急增。重要性分布若接近被积函数的主要贡献可降方差，选错反而升高。多重重要性采样按各方法产生某样本的概率加权；权重之和及支持集条件保证无偏，平方启发式代码指数为 2，MIS 不保证对每个问题都更优。俄罗斯轮盘省去部分昂贵求值，用存活概率校正；不降低每个估计的方差，却可能降低相同计算预算的误差。分裂复用共享计算以增加部分维度样本。
- 2.3 正文与各代码片段已读（9,625 字符）：逆 CDF 将均匀随机数映射为目标分布；离散权重不必预归一，SampleDiscrete 的线性查找适合单次采样，多次采样可考虑预处理后的 alias table；代码特别处理边界浮点舍入和返回重新映射的随机数。连续线性密度使用稳定的逆函数并限制输出低于 1。图与数学公式视觉核验待补。
- 2.4 正文与双线性采样代码已读（7,333 字符）：一一变换下密度需 Jacobian 行列式修正；二维非独立分布可先采边缘分布，再采条件分布。示例先采 y，再由给定 y 的线性分布采 x，逆操作顺序相反。文本声称一一变换的导数必须处处严格正或严格负，这需要额外条件：例如严格递增 x³ 的导数在 0 处为零；不能把原文此表述推广成一般定理。其公式的适用应注意可逆性、可微性及退化点。公式、图视觉核验待补。
- 第 2 章 Further Reading 全文及参考文献、Exercises 三题已读。延伸阅读指出有符号函数的重要性采样需要额外处理，且 Monte Carlo 程序的正确性涉及期望值，单次运行不足以判定，可采用统计测试。习题包括比较数值积分、检验误差随样本数变化以及扩展跨零的线性函数采样。未执行习题。第 2 章正文覆盖完成；公式与图像仍需逐项视觉核验，故不标记完整图文阅读。

### 第 3 章 Geometry and Transformations

- 首页与 3.1 正文已读：坐标数值依赖原点与线性无关基底，同一点可有不同坐标；点与向量虽均可存为三个分量，数学角色不同。pbrt 世界空间采用左手坐标系，坐标系选择影响几何运算实现。两张示意图及数学公式尚待视觉核验。
- 3.2 正文与列出的 C++ 代码已读（8,789 字符）：Tuple2/3 以子类模板与分量类型参数复用运算，同时保留向量、点等子类类型和混合数值类型提升；零初始化，调试构建检查 NaN；提供具名分量、索引和逐分量运算。书明确省略部分运算符实现，不能称已阅读完整源代码。
- 3.3 正文和所示代码已读（13,293 字符）：向量范数与归一化，点积、叉积、投影及 Gram–Schmidt；AngleBetween 要求输入是单位向量，以反正弦形式改善接近平行或反向时精度；叉积用 DifferenceOfProducts 控制浮点误差，局部坐标系构造也避免数值消去。零向量归一化及退化情况不可忽视。图和公式视觉核验待补。
- 3.4–3.5 正文及页面所示代码已读：点加向量得到点、点减点得到位移向量；法线垂直表面但不是必然单位长度，且在变换时与普通向量不同。FaceForward 按点积把第一个参数翻到与第二参数同一半球，参数顺序不可随意交换。图 3.7 未作视觉核验；部分代码原书省略。
- 3.6 正文及代码已读：光线由原点、方向、时间和起点介质表示，参数式点为 o+td；RayDifferential 携带相邻辅助光线估算纹理覆盖范围，使用前检查 hasDifferentials，多样本时缩放间隔避免过度模糊。图 3.8 尚待视觉核验。
- 3.7 正文与所示代码已读（13,966 字符）：轴对齐包围盒用两对角顶点，默认反向极值代表空盒；并集、交集直接赋值以避免构造器重新排序误把无效盒变成大盒。范围判定区分含上边界和不含上边界；整数迭代不访问上界。书中 IsEmpty 包含零厚度，IsDegenerate 则判断最小值严格大于最大值，两者不能混为一谈。图 3.9–3.11 待视觉核验。
- 3.8 全部正文及展示代码已读（29,190 字符）：单位球面面积对应立体角（全空间 4π），球面三角形面积可由角盈余或更稳定的 atan2 公式求出；经纬参数化极区失真，八面体编码可用 4 字节近似存单位方向，等面积球面映射则适合按相同立体角存储数据。方向锥可用于剔除不照射某位置的光源；通过包围球估计的锥可能偏保守。空锥和整球有明确编码，合并时不能简单取方向均值。其部分逆映射和四边形面积实现书中省略；图 3.12–3.24 与公式尚待视觉核验。
- 3.9 全部正文及展示代码已读（24,033 字符）：变换可以解释为同一坐标框架内移动物体，也可以解释为坐标框架转换，需区分；齐次坐标中点权重为 1、方向权重为 0，因而平移影响点而不影响方向。Transform 同存矩阵及逆矩阵并以共享实例减内存；不可逆矩阵的逆置 NaN。旋转矩阵逆为转置，任意方向对齐用两次 Householder 反射来避免接近平行时不稳定；look-at 使用位置、目标和上方向建立相机框架，要求这些方向不退化。图 3.25–3.28、公式视觉核验待补，书中省略部分旋转代码。
- 3.10–3.11 全部正文和网页显示代码已读：一般非均匀变换下法线以逆矩阵的转置变换才能保持与切线正交；变换复合 A*B*C 的作用顺序是先 C 后 B 再 A；只有对于正交归一框架，法线可与向量一样变换。交互记录以区间保存位置误差，区分介质散射与表面交点；表面法线和着色法线各自保留，并依指定的可信方向调至同半球。
- 第 3 章 Further Reading 和四题 Exercises 全部文字已读，习题没有执行。第 3 章正文、书中可见代码及文字读完；所有图和复杂公式仍待逐项视觉核验，不能标记为完整图文通读。第 4 章及以后尚未读。暂停本书以处理父任务安排的《善恶的彼岸》草稿；原书无下载，仅浏览器临时截图已删除。

### 第 4 章 Radiometry, Spectra, and Color

- 第 4 章首页与 4.1 全部正文及表格已读（16,811 字符）。辐射度学描述光传播，pbrt 以几何光学为近似，假设线性、能量守恒、非偏振、不考虑荧光和磷光及稳态；衍射、干涉不属于该基本模型的直接描述。可见波段约 380–780 nm，物理光谱分布与人类颜色感知不能混同。
- 光通量是单位时间能量；辐照度是单位面积入射通量，辐射出射度对应出射，点光源辐射强度涉及方向；辐亮度同时按投影面积与立体角计量，在空空间沿射线保持不变。方向约定入射与出射向量都从表面指向外侧；光谱量随波长变化，亮度依据人眼光谱响应加权。图 4.1–4.4 和数学公式还需视觉核验；网页纯文字会漏上下标，表格单位以图形公式为准，不声称完整图文核验。
- 现已视觉核验图 4.1–4.4：同心球面上的通量、倾斜入射照射较大面积、微分投影面积和立体角、入射与出射方向约定均与前述理解一致；公式本身仍需核验。
- 4.2 全文（6,168 字符）、公式可访问标题及图 4.5–4.9 已读/视觉查看：半球入射辐亮度积分需余弦权重；投影立体角将该权重并入测度，球坐标有 sinθ 雅可比；常数辐亮度时辐照度为 πL。面积与立体角换元涉及发光面朝向的余弦和距离平方，结果还需考虑实际可见性与适用的朝向。公式的无障碍标题有缺失下标，尚未完整视觉逐式核验。
- 4.3 全部正文（8,122 字符）及图 4.10–4.11 已读/视觉查看：BRDF 用同一点入射与出射方向描述反射，透射由 BTDF 表示，合称 BSDF；物理 BRDF 的约束是积分意义的能量守恒，数值本身不必小于一。BSSRDF 描述从一处进入、另一处离开的次表面散射，额外对面积积分；不可把局部 BRDF 当成所有材质的完整模型。公式仍待逐式视觉核验。第 4.4 节起尚未读。
- 4.4 全部正文及页面所示 Blackbody 代码已读（12,791 字符），图 4.12–4.15 已视觉查看：灯具发光机制不同；黑体谱随温度变化，Stefan–Boltzmann 总辐射出射度随绝对温度四次方增长。代码将输入纳米换算米并计算 Planck 辐亮度；色温只有在光谱形状适合比较时才有意义，不能由色温还原任意光谱。标准光源 A、D65 与 F4/F9 的曲线形状不同，后两者有明显峰值。公式仍未逐式视觉核验；非黑体 Kirchhoff 关系依热平衡等条件，且不应忽略透射。
- 4.5 完整正文和页面展示代码已读（27,168 字符），图 4.16–4.17 已视觉查看：柠檬皮反射率在可见波段随波长变化，分段线性谱以样本之间插值。Spectrum 以 tagged pointer 分派；密集谱按 1 nm 保存，分段线性谱可针对变化区域加点；黑体谱使用峰值归一化。pbrt 默认对路径采用 4 个波长样本，SampledSpectrum 保存值、SampledWavelengths 分别保存波长与 PDF，不能混用不同波长样本；色散时只保留一个波长并按存活概率调整 PDF。部分构造器与方法原书省略，代码未执行；公式尚未逐式视觉核验。
- 4.6 全部正文与页面展示代码已读（53,674 字符），图 4.18–4.32 已逐图观察：XYZ 匹配曲线与色度图、显示设备发射谱、不同色域、单/四波长图像噪声、两个场景的样本效率曲线、反射谱、sigmoid 和 RGB 拟合图。图 4.31 色条小字未逐项精确核对，公式仍需逐式视觉核验。
- 色彩是观察者对光谱的感知；不同光谱可同色异谱。RGB 数值必须附带色域及白点；颜色三分量相加与光谱相加一致，但逐分量相乘不等于先相乘光谱再转色，且结果依颜色空间而变。示例中简单场景增加波长数大幅改善误差，但复杂场景中其他噪声占主导，不能将其效率倍数或最佳样本数推广；默认四波长是折中而非普适最优。
- 从 RGB 重建光谱欠定：实现选取受 sigmoid 约束的平滑二次模型，针对各色域预计算系数表并三线性插值；同色异谱使重建不保证原物理谱。反射率、无界量与光源谱有不同约束；光源版本还乘色空间照明光谱。代码未执行，优化生成过程和部分方法原书未展示。
- 第 4 章 Further Reading 全文及参考文献（18,031 字符）和四道 Exercises 已读，未实际做题。延伸阅读指出辐射量混淆可能只差一个余弦，使用带单位的类型可在编译期捕捉部分错误；高温下材质 BRDF 可能变化，直接用黑体谱并不能涵盖所有发射体。4.1–4.6 的正文、可见代码、延伸阅读和习题已覆盖；4.1–4.32 图示已观察，4.31 的细小色条和全章公式仍需逐式视觉核验，不能声称完整图文通读。代码未运行。

### 第 5 章 Cameras and Film

- 章节首页与 5.1 全部正文及网页代码已读（20,917 字符）。针孔相机无法呈现镜头景深和像差；Camera 生成归一化方向光线、时间与权重，差分光线为纹理抗锯齿提供面积估计。色散可令相机终止次级波长；快门时间采样可形成运动模糊。
- 相机世界空间以相机为原点但保留世界轴方向，可缓解远离世界原点时的浮点精度问题，同时保留轴对齐结构的优势；本书汽车场景中相机空间的 27% 耗时增加是该场景实测而非普适结论。CameraTransform 将运动留在相机到渲染空间的变换中；差分求导正负两方向试探以处理镜头边缘有效光线缺失。
- 图 5.1 交互三幅已逐项点开并视觉查看：平移至远离原点的世界空间图明显破碎，相机世界空间图恢复车身细节但视点有微小偏移；它们的差异不应概括为所有情况下完全无误。5.1 公式仍待逐式视觉核验，未执行代码。
- 5.2 全部正文与网页所示代码已读（30,555 字符）；静态示意图 5.2、5.3、5.5–5.9、5.12–5.14 已查看，交互图 5.4 两种投影与 5.10 三档光圈已切换查看，5.11、5.15 的高/低采样景深画面已看。正交投影保平行但无近大远小；透视投影有缩短效果。有限光圈薄透镜模型先选镜头位置，再朝焦平面对应点发射光线，焦平面外形成弥散圆，通常光圈越大虚化越明显；少量镜头样本可造成噪声。部分差分代码原书省略，公式需逐式视觉复核。
- 5.3 全部正文和页面所示代码已读（5,140 字符），交互图 5.16 的等距矩形与等面积两种映射均已切换查看：前者经纬线直但极区畸变，后者按相同立体角分配相同面积，适合环境光图；非线性映射不能由单个 4×4 投影矩阵表达。网页代码示例 `sample.pfilm` 与 5.1 定义的 `pFilm` 大小写不一致，尚未检查官方源码，不能声称代码可直接编译；没有执行代码。公式仍需视觉核验。
- 5.4 全文及页面展示代码已读（52,737 字符），图 5.17–5.25 已逐图查看；5.19、5.20、5.22、5.25 的各个交互画面均切换核对。光圈面积、曝光时间、像素面积及镜头投影影响测量；简化相机为方便比较不计算全部辐射效应，RealisticCamera 才考虑镜头权重。PixelSensor 模拟响应、曝光、白平衡，但不模拟马赛克、散粒噪声、溢出和滚动快门；真实数字相机提高 ISO 会放大测量噪声，不能直接把 pbrt 的理想化行为当成真实相机表现。
- 传感器响应的波长重要性采样在所示场景降低色噪；不是任意场景都保证相同收益。每像素滤波重要性采样保留采样结构并减少并发冲突，所用加权估计有小偏差。RGBFilm 以双精度累计参考图，限制极亮样本可减少噪点但损失能量并引入偏差；AddSample 与可并发写入的 AddSplat 同步假设不同。GBufferFilm 和 SpectralFilm 的完整实现书中未展示；代码未运行。公式仍待逐式视觉核验。
- 第 5 章 Further Reading（20,280 字符）及九道 Exercises 已读，未做题。习题涉及滚动快门、焦点堆栈、光场、去噪和并发累加确定性；AddSplat 的原子操作仍不保证浮点加法顺序固定。第 5 章正文、页面所示代码、图 5.1–5.25、延伸阅读与习题已覆盖；公式仍需逐式视觉核验，代码未执行，故不能称完整图文通读。

### 第 6 章 Shapes

- 首页及 6.1 全部正文和页面所示代码已读（20,816 字符）；图 6.1–6.2 已视觉查看。Shape 隔离几何，Primitive 另关联材质等；包围盒由逐轴 slab 的光线参数区间取交来测试，处理平行方向的无穷及边界上的 NaN 有讲究。预计算倒数和符号在书中测试带来约 15% 总渲染时间改善，此值依场景实现而定。
- 曲面相交结果按最近有效 t 返回；经仿射变换到对象空间时若不归一化方向，参数 t 保持一致，归一化则需校正。面积采样 PDF 和参考点立体角采样 PDF 的测度不同，不可混用；书中对应 PDF 接口假定输入已在形状上或方向已相交。公式未逐式视觉核验，代码未执行；接下来从 6.2 开始。
- 6.2 全部正文与所示代码已读（35,287 字符），图 6.3–6.6 已视觉查看：球可隐式求交、参数式贴图，也可按 z 和方位角裁剪；先计算轻量交点，再构造完整 SurfaceInteraction。二次方程采用稳定形式与区间界限；较近交点被裁剪时需尝试较远交点，球极点及法线微分的退化要防数值错误。对于球形光源，外部参考点的方向锥采样避免背面浪费，极小角度使用近似防止抵消。所示采样代码以完整球与半径推导；裁剪球及非均匀变换下的采样/面积适用性未额外核实，不应泛化为已验证的任意椭球结论。公式仍待逐式视觉核验，代码未执行。
- 6.3 全部正文和所示代码已读（10,960 字符），图 6.7–6.8 已查看。圆柱侧面可视为卷起的矩形，z 与方位角均匀采样在该参数化下得到均匀面积；相交先解二次方程，再按高度及角度裁剪并可能尝试另一根。其方向采样采用面积采样再换算立体角，未像球形光源那样专门限制方向锥。所写面积公式是对象空间圆柱侧面，不能未经验证推广至任意非均匀变换；公式需逐式视觉核验，代码未执行。
- 6.4 全部正文和展示代码已读（8,950 字符），图 6.9–6.10 已看：圆盘求交先与所在平面相交，再按内外半径和角度裁剪；平行平面且共面也按无交处理。作者明确指出所展示的圆盘面积采样没有处理环孔或部分角度，是已知 bug 并留给习题，不能称其正确支持裁剪圆盘。公式仍待逐式视觉核验，代码未执行。

### 6.5 Triangle Meshes（正文文字与页面显示代码已读；图和数学公式仍待视觉核查）

- 逐段读取官方在线第四版 6.5 页面完整正文及页面显示的代码片段（约 69,187 字符）；公式在文本抽取中缺字，因此尚未逐式核验，不等同于图文公式全部通读。部分被作者省略的代码没有额外查源码。
- 共享顶点及索引减少网格内存；书中每三角形约 18 字节对比独立顶点 36 字节依赖封闭、低亏格网格及所述表示假设，不能当作所有网格的定律。BufferCache 分 64 个分片，共享锁查找后取得独占锁再检查，避免重复缓存；顶点预先变换至渲染空间。
- 求交将顶点平移、按光线最大方向分量重排并剪切，使问题变成二维原点与三角形的边函数测试；边缘值为零时回退双精度，同号测试和行列式退化测试后计算重心坐标及距离。纹理坐标退化时构造备用切线，几何法线与插值着色法线分开处理；书中说明 GPU 可复用命中信息的构造代码。
- 面积均匀采样采用保持样本分布的单位方形到三角形映射。近距离大三角光源按立体角采样可减少例子中的方差；很小或接近半球的立体角可能数值不稳，回退面积采样。球面三角形两阶段采样，再以双线性权重近似余弦项，PDF 必须匹配采样决策及逆映射；该近似及收益有条件，不能描述为所有场景必然更优。
- 图 6.11（Ganesha 扫描网格）默认画面及图 6.12–6.21 静态图已视觉查看：包括射线坐标系、边函数、球面三角形和采样分布；图 6.16 的龙与三角光源画面已查看，但交互对照及指标尚未核。6.5 的数学公式仍待视觉核验。图 6.14 的正值在有向线右侧，与正文一致而与图注左右说法相反，后续表述避免依赖该图注。

### 6.6 Bilinear Patches（正文文字与页面显示代码已读；图和数学公式待视觉核查）

- 逐段读取本节页面全部约 43,820 字符正文、显示代码及图注；页面未呈现的代码未阅读，数学公式从文本抽取时缺字，图 6.22–6.28 已视觉核对，其中 6.26 的均匀和重要性采样两种画面均已查看，原例图注称均方误差改善 2.28 倍，仅适用于该示例。6.28 色条边缘在拼图截图中部分截断，数值细节未逐项核实。
- 四顶点不必共面，双线性插值允许简单曲面；固定任一参数得到直线。网格共享顶点数据，构造函数接收网格指针以规避并行初始化时全局数组重新分配导致的不安全访问。矩形面积用边长乘积，一般曲面面积数值近似而非宣称精确。
- 光线与曲面最多相交两次：求参数二次方程、检查参数范围并取有效的较近交点；用误差阈值防止光线原点后方误判。交点位置、纹理坐标、几何法线和插值着色法线分开处理。
- 对带图像发光分布的曲面按图像重要性采样；一般非矩形曲面用角点微分面积的双线性近似，参数采样并不严格等面积，PDF 必须换算面积测度。矩形可通过球面矩形采样，非矩形、极小立体角或图像分布则回退面积采样；余弦因子是近似权重，采样与 PDF 路径须一致。

### 6.7 Curves（正文文字与页面显示代码已读；图和数学公式待视觉核查）

- 逐段读完页面约 27,751 字符的正文和显示代码；未展示的代码未额外阅读。图 6.29–6.37 已视觉核对，包括毛绒兔默认画面、三种曲线、曲线包围盒及分段近似；抽取缺失的数学公式未逐式核对。
- 三次 Bézier 中心线配合沿程线性变化的宽度，表达毛发、草等细长物体。Flat 和 Cylinder 是面向射线的近似，后者通过改变着色法线营造圆柱外观，并非真实三维圆柱求交；Ribbon 根据端点法线插值得到方向。Curve 未实现面积采样，不能用作面积光源。
- 曲线共享控制数据，分段有利于更紧的包围盒。求交将曲线变到射线坐标系，先用保守包围盒剔除，递归细分后以近线性段求近似最近位置，再检查端点、宽度和射线区间；阴影射线可遇到任一交点即返回，普通射线需要比较最近交点。Ribbon 的可见宽度随方向投影变化。

### 6.8 Managing Rounding Error（正文文字与页面显示代码已读；图和公式待视觉核查）

- 逐段读取加载完成后的页面约 71,573 字符、代码和图注；公式文本抽取缺失，未作逐式视觉核验，图 6.38–6.41、6.43–6.46 已视觉核对；交互比较图 6.42 的传统判别式及改进判别式两种画面也已视觉查看。书中省略的代码没有另查。
- 固定射线偏移过小会自相交，过大则漏掉邻近遮挡。IEEE 浮点、ULP、非正规数、无穷及 NaN、向最近值舍入、融合乘加、误差传播和相消构成分析基础；误差与运算次序有关，区间运算可在运行时保守追踪但有开销。
- 包围盒求交扩展远端以免漏交；球和柱的二次判别式重新组织以减少相消，输入已经受损时只靠差积函数无法恢复精度。三角形共享边采用一致变换及边函数，极少数边值为零时用双精度回退；文中性能数字依赖其基准。
- 球、柱命中点可重投影到表面，三角形和双线性曲面使用参数插值及误差界；重投影的界不覆盖原始切向误差。曲线宽度可能要求较大偏移。变换也引入误差，书中明确指出 projective 矩阵且齐次坐标不为一时相应界代码有缺陷。
- 由误差盒和表面法线计算射线出发点，再向外推进一个可表示浮点数；此方法依赖局部近似平面等前提，并非消除一切误差。面积光源另一端的阴影射线问题仍用 ShadowEpsilon；三角形和双线性曲面另估计命中距离误差。作者报告该方案在其测试中约增 20% 光追时间，不能推广成普遍性能结论。

### 第 6 章 Further Reading 与 Exercises

- 阅读延伸阅读论述及参考文献列表和习题文字，图 6.47 已查看；习题中的嵌入公式尚未视觉核验，也未运行题目或实现代码。文献包括抗漏水三角形求交、双线性曲面、曲线与面积光源采样、浮点误差和保守偏移。
- 习题明确指出：现有 Triangle 实现的平移与剪切误差还须纳入包围盒范围，才能修补整体 watertightness 的一个缺口；因此不可把 6.8.4 中的边函数分析延伸为整个实现无条件绝不漏光。习题还明确要求修复 Sphere 和 Disk 对部分形状采样的已知缺陷。

### 第 7 章引言（正文文字已读）

- Shape 只提供几何接口；CPU 的 Primitive 将几何与材质等属性组合，并以包围盒层次 BVH 和在线版附带的自适应空间细分 kd 树减少逐对象求交。GPU 路径借助 GPU 光追 API 使用不同表示，本章加速结构只用于 CPU；不能把此实现直接描述为 GPU 内部结构。

### 7.1 Primitive Interface and Geometric Primitives（正文文字与页面显示代码已读；图待视觉核查）

- 已分段读取页面约 18,157 字符正文、显示代码与图注；作者省略的实现未额外核读。图 7.1 的三组针叶边缘对比及图 7.2 的户外植被默认画面已视觉查看；非文字公式未单独核验。
- Primitive 将 Shape 与材料、发光、介质界面和可选 alpha 联系；中间 alpha 以基于射线的确定性哈希做随机接受，拒绝命中后继续查找同一形状更远的交点（如球后表面）。不带 alpha 的常见路径可调用更便宜的布尔求交。
- SimplePrimitive 仅存形状与材质，作者称该实现节省 32 字节。实例化共享几何，再由 TransformedPrimitive 放置；书中植物场景的 31 个植物模型、23,241 株及 31 亿实例三角形只是具体例子。AnimatedPrimitive 用随时间变化的变换和运动包围盒，不能据此推断已支持每顶点形变。

### 7.2 Aggregates（全文文字已读）

- 空间划分把空间切分、登记相交图元；对象划分把图元分组并以包围体逐级剔除。BVH 属于对象划分，在线版 kd 树属于空间划分；书中认为两类各有成功应用，并不宣称一种原则上总优。聚合体不覆盖真正被命中的图元提供的材质、光源和介质属性。

### 7.3 Bounding Volume Hierarchies（正文文字与显示代码已读；图和公式待核）

- 页面加载后约 68,929 字符，已分段连续读完正文和显示代码；图 7.3–7.13 已视觉查看，7.12 色条部分文字被拼图截图裁切，精确数值未逐项核实；文本抽取缺失的公式仍待视觉核验。当前浏览地址 https://pbr-book.org/4ed/Primitives_and_Intersection_Acceleration/Bounding_Volume_Hierarchies 。
- 二叉 BVH 对对象分组、叶结点存图元；命不中包围盒就跳过整个子树。构建先算每个图元包围盒、递归构树、重排图元使叶子连续，最后转为紧凑线性表示。以质心最大跨度选轴；重合质心或零面积等情况停止分裂。Middle 按质心中点分组，无法分成两组时改用 EqualCounts；大规模递归可并行，线程局部内存分配和原子偏移避免冲突。SAH 默认，HLBVH 构造更易并行但树质量权衡依场景而异，不能泛化成总速度优势。

- SAH 将遍历和几何求交成本结合，在均匀分布随机射线等假设下用子包围体与父包围体表面积比估计概率；实现只试 12 个桶的边界，比较分裂与叶结点成本。HLBVH 以质心 Morton 编码排序、并行构建小树，再用 SAH 构建上层；只看质心会忽略图元大小差异。线性数组按深度优先布局，并以射线方向选择近似前后顺序；发现更近命中后缩短搜索范围。

### 第 7 章 Further Reading 与 Exercises

- 已分段阅读延伸阅读正文、参考文献列表及全部习题文字；嵌入公式没有逐项视觉核验，习题没有实际实现。研究史涵盖网格、BVH、kd 树、SAH、构建和遍历的并行与内存取舍。
- 延伸阅读提醒 SAH 模型依赖简化射线分布，估算成本更低的树未必实测更快；习题再次明确当前三角形剪切与 BVH 包围盒的组合仍可能漏掉有效交点。作者多次提到在线 KdTreeAggregate 实现，但本第四版当前目录未列独立 kd 树章节，尚未确认该实现正文地址，不能当作已读。

### 第 8 章引言（正文文字已读）

- 连续胶片平面辐射度需要用有限样本形成像素；采样与重建不慎会带来伪影。章节连接傅里叶采样理论、蒙特卡洛积分误差、采样器及将附近样本合成像素的滤波器。

### 8.1 Sampling Theory（正文文字与页面显示代码已读；图、表和公式待视觉核验）

- 分段读完本节约 35,215 字符正文、图表说明和显示代码；图 8.1–8.15 已视觉查看；表 8.1 和内嵌公式尚未逐项视觉核验，抽取结果缺失数学符号。
- 区分图像中的点样本与显示设备的实际发光像素。理想带限信号在满足采样定理条件时可用无限范围 sinc 精确重建；实际图形中的边界不带限，有限采样会频谱重叠、产生混叠。方框滤波易实现但并非理想重建；预滤波去除高频的代价是模糊细节。
- 自适应采样不能仅凭相邻样本断定中间一定平滑或存在混叠。时间、镜头位置和积分器随机维度同样需要采样；抖动可把结构性混叠转为随机噪声，功率谱的低频能量与视觉误差有关，但书中明确以自然图像低频能量占优为假设。蓝噪声示例显示邻近点差异较多。

### 8.2 Sampling and Integration（正文文字已读；图和公式待核验）

- 已分段阅读本节约 17,497 字符的正文及图注；图 8.16–8.19 已视觉查看，8.17 色条数字被拼图截断；内嵌公式尚未逐项视觉核验。
- 重建质量、积分方差和视觉观感是不同评价维度：蓝噪声可能看起来更好而数值误差并未降低。傅里叶方差分析采用均匀等权、无偏、环面平移齐次等具体假设，某些分层方式在齐次化后可能受损；积分的理想采样条件与完整信号重建不同。
- Poisson disk 的低频特性及渐近方差分析不能推断所有有限样本都劣于抖动；书中特别说明小样本可能相反。低差异度比较点集在区域中的比例和区域体积，序列在可变样本数场景更灵活。QMC 为确定性，不能直接用随机估计量的方差衡量；随机化 QMC 在保留结构的同时恢复统计分析，但应用有适用条件。

### 8.3 Sampling Interface（正文文字与页面显示代码已读；图待核验）

- 已读完整约 8,589 字符正文、显示代码和图注；图 8.20 的两种采样画面及图 8.21 维度示意已视觉查看。例图中采样质量对比是在每像素 8 样本下的特定场景，不能泛化为固定收益。
- Sampler 按需提供高维样本，StartPixelSample 用像素和样本序号设定可复现状态，Get1D/Get2D 提供维度，GetPixel2D 可专门处理胶片坐标。条件分支若改变维度消费顺序，可能破坏采样器的分布设计；每线程克隆有状态 Sampler 避免并发共享。

### 8.4 Independent Sampler（正文文字与页面显示代码已读）

- 读完约 3,867 字符正文和显示代码；无章节图。每次请求返回独立均匀伪随机数，基于像素与种子确定 RNG 序列，再按样本索引和起始维度偏移，以便重现与调试。它是评估其他采样器的基线；对高频能量显著的被积函数可能不比复杂方法差，但本章作者认为在注重普通渲染画质时通常不宜选它。文内少量数学记号待视觉核验。

### 8.5 Stratified Sampler（正文文字与显示代码已读；图和公式待核）

- 分段读完约 12,806 字符文字、显示代码及图注；图 8.22、8.24、8.26 已视觉查看；交互图 8.23、8.25 及公式待视觉核验。
- 每个低维分层区内取一个样本，抖动将规则伪影转为噪声；高维直接分层样本数会急剧增长，故分别生成图像、时间和镜头样本并随机配对。这个方法只保证各低维投影分层，不能称完整高维每格都取样。
- 采样器基于像素、维度和种子生成相同置换，避免每样本建立显式数组；如果把样本编号也放入置换种子，会破坏同一像素的置换一致性。图中提及某些二维分层样本投影到一个轴仍会聚集，不能保证任意投影均匀。

### 8.6 Halton Sampler（正文文字与显示代码已读；图表和公式待核）

- 分段读完全节约 34,139 字符正文及显示代码；图 8.27–8.33 已视觉查看；表 8.2–8.3 及公式待视觉核验，作者未展示的求索引代码未另查。
- 基数反演将整数各位倒置成小数；Halton 在互质基数上构造可续接低差异序列，Hammersley 需要预定点数。高维投影可能出现规则纹理，数字置换或 Owen scrambling 可打散结构；后者的快速收敛论断仅针对给定的光滑函数类别等条件。
- 图像位置采用前两维跨像素分布，通过反演和互质步长找到目标像素对应序列索引；分辨率超过实现限制时重复样本瓦片。完整图像分辨率而非裁切尺寸用于初始化，便于相同像素重现。首两维用于像素，其余维度按选定随机化策略生成。
- 高维龙模型场景与简单高斯、旋转棋盘的误差曲线表明方法比较受被积函数与样本数影响，不能将某个数值误差改善倍数当普遍保证；规则 Halton 视觉上仍可能出现结构化别名。

### 8.7 Sobol’ Samplers（正文文字与显示代码已读；图和公式待核）

- 分段读完本节约 41,705 字符正文与显示代码；图 8.34–8.37、8.39–8.44、8.46–8.47 已视觉查看；交互图 8.38、8.45 及数学公式仍待核验，省略实现未额外读取。
- Sobol’ 用不同维度的二进制生成矩阵和异或生成低差异序列；其前两维在特定二进制基本区间满足分层。数字置换、近似快速 Owen 和逐位 Owen 各有成本及频谱差异，快速版本并非与完整 Owen 等价。
- 全局 Sobol 跨相邻像素组织样本，但某些低维投影仍可能聚集或形成棋盘；Padded Sobol 更注重单独一维、二维的分布。ZSobol 使用 Morton 顺序和分层随机置换把邻近像素的误差分配得更像蓝噪声，是书中默认采样器；蓝噪声带来的主观改善不能等同于数值误差必然降低。
- 景深比较中各算法表现随场景与样本数变化，作者示例中 Halton 在该特定场景甚至高于分层采样的误差；不应将低差异或某一种采样器描述为所有场景最优。

### 8.8 Image Reconstruction（正文文字与显示代码已读；图和公式待核）

- 分段读完约 26,851 字符正文和显示代码；图 8.49–8.56 已视觉查看；交互图 8.48 与公式尚待视觉核验。未展示的滤波实现未额外查阅。
- 理想处理依次重建、预滤和在像素位置采样，实践因信号非带限、样本非均匀和 sinc 无限支持无法照搬。滤波器选择在模糊、锐度、振铃和混叠间取舍；无单一滤波器对所有场景最优。
- Filter 接口提供半径、求值、积分及采样权重。FilterSampler 使用表格近似的同一分布计算采样与权重以减少不匹配导致的方差，而这也意味着使用近似滤波器；需处理带负瓣的 Mitchell 和 Lanczos 等函数，不能简单称所有权重都相同。
- 箱形滤波快但容易漏高频，三角滤波权重线性递减，高斯倾向柔化且是本实现默认值；Mitchell 的负瓣使边缘锐利但可能振铃，窗化 sinc 以有限支持降低长程振铃而非彻底消除。

### 第 8 章 Further Reading 与 Exercises

- 已分段读完延伸阅读论述、参考文献列表及全部习题文字；习题未实际实现。延伸阅读强调依同一批数据既决定增采样又计入图像可能引入偏差，pbrt 书中实现并未提供自适应采样器；研究还比较低差异、蓝噪声、随机化及重建滤波的不同目标。
- 第 8 章正文及末尾文字已覆盖；6、7、8 章及此前数学公式仍有视觉核验缺口，8.5–8.8 各节图和 8.6 表仍待查看，因此尚不能说本章图文公式完整核验。

### 第 9 章引言（正文文字已读；图待核）

- 反射模型可来自实测、现象拟合、微结构模拟、波动光学或几何光学。BRDF/BTDF 是单个表面点的入射与出射模型，不代替显著的次表面传播；材质在表面的空间变化另由纹理处理。
- 散射可粗分漫反射、光滑高光、理想镜面和逆反射，真实表面常混合；各向同性或异性指绕法线旋转时分布是否变化。图 9.1 尚待视觉查看。

### 9.1 BSDF Representation（正文文字与页面显示代码已读；图与公式待核）

- 分段读完全节约 22,224 字符正文及显示代码；图 9.2–9.3 已视觉查看；数学公式尚未视觉核验。
- BxDF 在局部着色坐标系实现散射求值、方向采样与 PDF；BSDF 负责与渲染空间转换。方向约定均指向表面外侧，几何法线和着色法线可能不同；TransportMode 用来区分传播模式，以处理不对称散射。
- 该接口默认不同波长互不转换，荧光需要更一般的波长转换表示。镜面方向的 delta 分布不能当普通有限密度：书中采样时用约定使相应 delta 在估计量中抵消，而单独对任意方向求 PDF 返回零；分层模拟得到成比例 PDF 时还需要特别处理。
- 反射率可通过样本估计；采样可能失败，切平面方向和零 PDF 等被包装层排除。章节中提到面向 GPU 的按类型直接派发与 CPU 通用封装相配合。

### 9.2 Diffuse Reflection（正文文字与页面显示代码已读；图待核）

- 读完约 4,455 字符文字及代码；交互图 9.4 尚待查看。Lambertian 是等方向漫反射近似，掠射角的镜面反射偏差可能明显；其 BRDF 的归一化系数使半球积分符合反射率。
- 尽管 BRDF 本身为常数，光照积分中仍有入射余弦项，按余弦分布采样可匹配该部分。书中 4 样本例子的 MSE 改善是场景特定结果；采样和 PDF 必须满足同半球及反射标志条件。

### 9.3 Specular Reflection and Transmission（正文文字与显示代码已读；图表公式待核）

- 分段读完约 26,838 字符正文、代码与图注；图 9.5–9.7、9.10–9.13 已查看；交互图 9.8–9.9、表 9.1 及公式尚待逐项视觉核验。抽取缺失的单位与表达式不作为已核对数值。
- 几何光学是光的波动行为的近似，细结构可能需要波动模型。书中将金属视为不透光，并说明极薄金属膜可透光；半导体未被该实现单独建模。折射率随波长变化，玻璃等可产生色散。
- 反射方向遵循角度对称；折射方向由两侧相对折射率与入射角决定，从内部入射时需翻转法线和倒转折射率，全内反射无折射方向。Fresnel 决定反射比例随角度变化，书中计算对两种偏振取平均而非完整模拟偏振。
- 导体的复折射率同时表征传播与吸收，其光学吸收系数和后面介质体吸收并非同尺度的同一量；具体符号约定随波的定义变化。书中的导体实现求反射并省略吸收介质中的实际透射方向。

### 9.4 Conductor BRDF（正文文字与显示代码已读；公式待核）

- 读完全节约 5,710 字符文字及代码；嵌入公式待视觉核验。光滑导体模型将镜面反射方向与复折射率决定的 Fresnel 反射率结合，其余入射能量在导体内被吸收。采样镜面方向时返回约定 PDF，而对一般方向求值与 PDF 返回零，体现 delta 分布的特殊约定；粗糙部分留待 9.6。

### 9.5 Dielectric BSDF（正文文字与显示代码已读；图公式待核）

- 分段读完全节约 18,102 字符文字与显示代码；图 9.14–9.19 及公式尚待视觉核验。光滑界面按照 Fresnel 反射和透射贡献随机选路，同时尊重调用方只允许反射或透射的限制；折射遇全反射或数值不一致可能返回无效样本。
- 薄介质模型专用于相距很近、平行且折射率互逆的两个界面，将多次内反射的能量级数合并，忽略出射的横向位移；并非一般厚玻璃或复杂形状的准确替代。
- 折射改变立体角使辐亮度在界面两侧按折射率关系变化，这不是创造或损失能量；BTDF 与反向路径计算需区别 radiance 和 importance 的伴随形式。

### 9.6 Roughness Using Microfacet Theory（正文文字与显示代码已读；图公式待核）

- 分段读完全节约 35,644 字符正文和显示代码；图 9.20–9.31 及公式尚待视觉核验。
- 用大量不可单独分辨的微面统计描述粗糙度，避免直接存储和求交极细网格；Trowbridge–Reitz 分布支持各向异性，掠射角具有较长尾部。掩蔽与阴影需要统计近似；Smith 模型对高度与法线独立性作出简化，相关遮蔽项考虑共同可见性。
- 可见法线采样把椭球通过变换简化为半球投影，再还原；从半程方向变到入射方向必须用雅可比变换对应 PDF。Torrance–Sparrow 组合微面分布、Fresnel 与遮蔽项；Fresnel 角度相对微面而非宏表面。
- 本实现只模拟一次微面交互；射入宏表面下方的样本被拒，忽略微面间多次反射可能让粗糙表面偏暗。这是明确模型限制，不应声称完美能量守恒或适用于所有微结构。

### 9.7 Rough Dielectric BSDF（正文文字与显示代码已读；图公式待核）

- 读完全节约 9,974 字符正文与显示代码；交互图 9.32 和公式待视觉核验。粗糙介质从可见微面法线采样，再按 Fresnel 决定反射或折射；透射的广义半程向量和变量变换不同于反射，PDF 还要包含离散分支概率。实现排除背面微面、切向和不一致的折射结果，并对 radiance/importance 的非对称处理保持一致。

### 9.8 Measured BSDFs（正文文字与显示代码已读；图公式待核）

- 分段读完全节约 24,500 字符文字和显示代码；图 9.33–9.38、公式待视觉核验，未展示的插值及文件读取实现未读。
- 实测 BRDF 能表示复杂漆、织物和波动光学色彩，但本 MeasuredBxDF 只实现表面反射；高光尖峰与四维角度测量使均匀密采昂贵。作者用可见微面法线映射集中测量，并变换数值使插值更稳定；测量材料不必严格服从微面模型，但偏离越大通常需要更密采样。
- 初始微面分布从更低维的逆反射测量及迭代估计获得，依赖推导中的模型假设；数据包含离散波长、方向和插值表，共享以节省内存。采样再根据光度分布重映射以降低权重变化，不能宣称完整还原所有材料或透射行为。

### 9.9 Scattering from Hair（正文文字与显示代码已读；图公式待核）

- 分段读完全节约 41,889 字符正文及显示代码；图 9.39–9.55 和公式待视觉核验，省略的实现与证明未另读。
- 毛发被近似为倾斜鳞片的粗糙介质圆柱与均匀吸收内芯；着色时把面向光线的 Curve 当作扫掠圆柱，依赖毛发不相互穿透、直径较小和局部照明变化缓慢等前提。模型未直接模拟内部体散射，不能概括为真实毛发全部光学效应。
- 区分纵向与方位方向，把表面反射及透射后零次、一次或多次内部反射分别建模；吸收、折射与尺度倾角共同形成不同颜色的高光。更高阶内部项合并近似，采样选择分量后采方向；颜色受色素与毛发之间多次散射共同影响。
- 作者明确指出该实现不满足互易性，尽管其测试未观察到伪影；浅色头发通常需要考虑更多毛发间反弹。公式、图示和示例具体数值未核之前不做精确引用。

### 第 9 章 Further Reading 与 Exercises

- 已分段读完延伸阅读文字、参考文献列表和全部习题文字；习题未执行，图 9.56 和内嵌公式待视觉核验。文献回顾从粗糙微面多次散射、层状材质、真实反射测量延伸到毛发、闪点及波动光学。
- 第 9 章目录中正文与末尾文字现已覆盖；本章图、表和公式仍大量待视觉核验，不能称图文完整通读。书中明确本实现不模拟偏振与荧光，且毛发 BSDF 有不互易等限制。

### 第 10 章引言（正文文字已读；图待核）

- 纹理负责在表面或空间中生成变化的数值/光谱，材质在交点求值纹理并配置相应 BSDF。图像纹理只是纹理的一种，也可组合程序化函数。高频纹理需按采样尺度预滤以降低混叠，单纯增加像素样本并非唯一方法；图 10.1 尚待视觉核验。

### 10.1 Texture Sampling and Antialiasing（正文文字与显示代码已读；图公式待核）

- 分段读完全节约 35,235 字符正文及显示代码；图 10.2–10.8 和公式尚待视觉核验。纹理滤波先估计图像采样间隔映射到纹理空间的尺度，再按尺度去掉无法表达的高频；作者关于每像素一个样本的说法针对纹理混叠，不代表光照蒙特卡洛噪声或几何混叠消失。
- 光线微分用相邻像素辅助射线与交点切平面相交估计屏幕变化，再用最小二乘得到参数坐标导数；高度弯曲表面、轮廓线和无微分路径会让近似失效或需相机估算回退。镜面反射/折射可以传播近似微分，极大值被丢弃以避免数值问题。
- 理想滤波含带限及像素滤波，实际可用纹理空间近似框平均、已知频率项预滤或多点超采样；这些近似与成本各异，不能声称一个箱形滤波在任何场景均理想。

### 10.2 Texture Coordinate Generation（正文文字与显示代码已读；图公式待核）

- 分段读完全节约 12,839 字符文字和显示代码；图 10.9–10.10 与公式待视觉核验。纹理映射把表面内在 uv 与可选二维 st 或三维坐标分开，并同时传递屏幕导数供滤波。UV 可缩放平移；球面、柱面、平面及三维变换适用于不同几何与图案。球极附近参数可能严重扭曲；柱面一个坐标可超出单位区间。
- TextureEvalContext 精简传入信息，作者说明主要是减少 GPU 离片内存读取；导数经链式法则变换，不能只变换采样点却忽略尺度。

### 10.3 Texture Interface and Basic Textures（正文文字与显示代码已读；图待核）

- 读完全节约 9,235 字符文字与显示代码；图 10.11–10.13 尚待视觉核验。标量纹理返回数值，光谱纹理仅返回请求波长的样本；常量纹理让材质统一使用同一接口且无需抗混叠。
- 缩放纹理把两个纹理相乘、混合纹理按因子插值，也可按表面法线方向混合。作者明确指出两种组合没有额外处理由乘积或混合引入的新高频，输入各自已滤波仍可能发生混叠；混合因子未被强制限制在 0 到 1，因此可外插。

### 10.4 Image Texture（正文文字与页面显示代码已读；图公式待核）

- 分段读完约 31,571 字符正文和显示代码；图 10.14–10.19 及公式待视觉核验。图像纹理以 texel 样本重建并按局部尺度预滤，图像方向、RGB 色空间、反射率/照明光谱解释等会影响结果。缓存以文件、滤波、边界和编码等为键共享 MIP 图。
- MIP 金字塔逐级降低分辨率，使大区域查询不需逐一访问全部原 texel；点、双线性和三线性是速度与质量的近似权衡。EWA 利用纹理微分构造方向可变的椭圆高斯足迹，更适合倾斜视角的各向异性，但限制轴长比可增加模糊，退化微分则回退双线性。

### 10.5 Material Interface and Implementations（正文文字与显示代码已读；图公式待核）

- 分段读完整约 39,236 字符正文和显示代码，图 10.20–10.24 和公式待视觉核验；书中仅选部分材质实现展示，省略代码未查。
- 材质从纹理求参数并构造对应 BxDF；模板与纹理求值器有助 GPU 按材质和开销组织执行，但 MixMaterial 因可嵌套、类型不固定而需特殊处理。混合材质按概率选其中一个，低样本可能有噪声；折射率随波长变化时实现跟踪单一波长路径，可能有额外方差。
- 法线贴图直接读取 RGB 法线，避免光谱重建噪声干扰方向，但该实现牺牲部分通用纹理映射/组合能力。凹凸贴图用位移纹理的有限差分修改着色法线，实际几何未被移动，因此不能产生真实轮廓或遮挡变化。

### 第 10 章 Further Reading 与 Exercises

- 已分段读完延伸阅读正文、参考文献列表及习题文字；习题未执行。资料涵盖射线足迹、MIP/EWA、程序化纹理、法线与凹凸滤波、真实位移及材质表示。
- 第 10 章目录所列正文和末尾文字已覆盖；本章图与数学公式仍待视觉核验。延伸阅读特别指出滤除凹凸/法线图高频时通常还需调整 BSDF，不能认为仅模糊法线输入就充分。

### 第 11 章引言及 11.1 Volume Scattering Processes（文字已读；图公式待核）

- 已读引言和 11.1 全部约 11,774 字符文字；图 11.1–11.8 与公式待视觉核验。介质中的吸收、发射、向外散射和向内散射都可能随位置、波长变化；本章采用粒子位置不相关、线性光学等假设，实际介质不总满足。吸收系数是单位距离的概率密度而非必须小于 1 的概率。
- 衰减由吸收和向外散射共同造成；向内散射可补充某方向的辐亮度。相位函数描述散射角分布，是归一化概率密度而非完整表面 BSDF；源函数合并发射和向内散射。多次散射的积分实现留到第 14 章，波长相关抽样细节亦延后。

### 11.2 Transmittance（文字及显示伪代码已读；图公式待核）

- 已读全节约 12,792 字符文字和显示伪代码；图 11.9–11.12 与公式待视觉核验。束透射率只描述吸收和向外散射造成的衰减，不包括发射或向内散射；沿射线分段相乘，正反对称则需要方向对称等条件。均匀介质可用 Beer 定律；空间变化时估算光学厚度再指数化一般产生偏差。
- 重要勘误待核：页面文字称对无偏光学厚度估计取负指数会低估透射率，然而依据凸函数 Jensen 不等式，期望的负指数应不小于真实透射率，即一般为高估。公式由页面文本抽取遗漏，须目视核查原式及原文上下文，不能沿用该处文字的低估结论。
- Null scattering 以足够大的 majorant 添入不改变光分布的虚拟粒子，使空间非均匀介质可按均匀速率取样。比率追踪累积权重；delta tracking 把真实粒子事件视为灭绝、虚拟事件则继续，并可抽取相互作用位置。效率与 majorant 和终止策略有关；不可把虚拟散射当作实际物理过程。

### 11.3 Phase Functions（文字与显示代码已读；图公式待核）

- 已读全节约 9,792 字符文字与显示代码；图 11.13–11.15 和公式待视觉核验。相函数是方向分布，介质旋转对称与相函数向各方向等强是不同概念；实现中两个方向都指离散射点，与常见散射文献的入射方向约定不同。
- Henyey–Greenstein 用一个不对称参数近似散射：正值偏前向、负值偏后向；平均余弦相同不意味着完整分布相同，单参数无法准确表达所有材料。实现直接按该相函数抽样，理想精确采样时 PDF 与函数值相等。

### 11.4 Media（文字和页面显示代码已读；图公式待核）

- 已分五段读完整节约 49,161 字符文字与显示代码；图 11.16–11.22 和公式待视觉核验。Medium 用表面标定内外介质，若场景介质配置彼此矛盾则不会自动纠正；空材质边界只切换介质、不会产生表面散射。页面列出五种实现：本节展开 homogeneous、grid、RGB grid；声称 CloudMedium 仅在线版呈现，但此页未展开，NanoVDBMedium 明确不讲，二者未读实现。
- 光线上的局部 majorant 分段由迭代器按前到后提供，可跳过无散射区域；空间变化大的介质使用网格和 DDA 降低虚拟散射，但网格过密也增加遍历开销。书中 64–256 每边体素的较优表现仅针对给定云场景及硬件，不能普遍推广。
- 普通网格以密度缩放基础光谱，可用黑体温度或固定光谱加空间强度表达发射；RGB 网格可表达多彩介质，先转换各网格点为光谱再插值，避免直接以 RGB 分量上界错误约束重建光谱。其保守 majorant 可能较松，尤其不同波长差异大时。

### 第 11 章 Further Reading 与 Exercises

- 已读全部延伸阅读、参考文献列表及习题文字，未执行习题。延伸阅读明确提醒，本章忽略体密度采样与抗混叠，三线性重建并非理想滤波；随机过滤一旦后接非线性函数也可能引入偏差。
- 第 11 章目录页面文字及所显示代码已覆盖；图 11.1–11.22 和数学公式仍待视觉核验。CloudMedium 网页实现是否另有入口尚未确定，未计入已读。

### 第 12 章引言、12.1 Light Interface、12.2 Point Lights（文字和显示代码已读；图公式待核）

- 已读第 12 章引言、12.1 约 16,720 字符和 12.2 约 22,709 字符正文及显示代码；图 12.1–12.12 和公式尚待视觉核验。光源接口需区分点位置/方向的 delta、面积和无限光源；取样返回的入射贡献还未计入遮挡或介质衰减。delta 光源的采样结果 PDF 约定与查询 PDF 的数值不同，必须结合其隐含分布理解。
- 理想点光源产生硬阴影，强度随距离平方衰减；聚光灯用内外角平滑衰减。投影灯将图像投射到场景，代码用最近邻以匹配分段常数的采样分布；测角光度灯用单通道图像调节不同方向强度，不通过图像设定颜色。多光源可随机抽样并按权重估计；具体方差受抽样方式影响。
- pbrt 可按光度单位指定灯，再转换为辐射量；光源变换在该实现中不支持动画。书中明确省略的一些方法、双向光传输及光线发射抽样在线章节尚未读。

### 12.3 Distant Lights、12.4 Area Lights、12.5 Infinite Area Lights（文字和显示代码已读；图公式待核）

- 分段读完三节约 5,107、10,274、36,154 字符；图 12.13–12.22 与公式尚未目视核验。远处方向光在各点方向相同，太阳只是近似而非数学上的单一方向。面积光按形状和方向发射，光源变大通常让半影变宽；图像发射的功率近似忽略 alpha 与 UV 扭曲时会有误差。
- 环境光可均匀发射、由图像提供方向变化，或通过人工指定的门窗区域限制采样；结合其他采样法的 MIS 补偿可让灯光采样集中于图像亮处，必须保留其他策略对遗漏方向的覆盖。门窗采样减少被遮挡方向上的浪费，但依赖门户设置及场景条件；环境图重新参数化时当前双线性重采样仍可能混叠。书中的效果和误差比是特定测试场景的结果。

### 12.6 Light Sampling（文字与显示代码已读；图公式待核）

- 分段读完全节约 59,352 字符文字与页面显示代码，图 12.23–12.33 及公式待视觉核验。利用线性性质，可随机选一个或少数光源并按选中概率加权估计总贡献；所有实际有贡献的项需要得到适当覆盖。均匀采样实现简单，按功率采样可改善某些场景，但不考虑局部距离和可见性，功率最大的光不一定最重要。
- 光源 BVH 根据包围范围、方向、功率及着色点估计重要性并沿树抽样；无穷远光源另行处理。其紧凑编码向保守方向量化，以避免错误剔除实际可能有贡献的光。作者将距离及重要性视作近似，书中图像的误差/时间收益是具体场景测量，不代表所有场景均如此。

### 第 12 章 Further Reading 与 Exercises

- 已读全部约 24,075 字符延伸阅读及参考文献列表、约 5,534 字符习题；未做习题。延伸阅读指出环境光仅按方向变化的假设在室内可能失准；习题还指出当前 BVH 灯采样未结合着色点 BSDF，且不包含更完整方法的自适应分裂等功能。
- 第 12 章目录正文、页面显示代码、延伸阅读及习题文字已覆盖；图 12.1–12.33 和数学公式尚待视觉核验，文中省略的实现及双向算法线上内容未计入。

### 第 13 章引言、13.1 The Light Transport Equation、13.2 Path Tracing（文字已读；图公式待核）

- 已分段读完引言、13.1 约 17,233 字符和 13.2 约 11,390 字符；图 13.1–13.5 和公式待视觉核验。光传输方程以能量守恒表达自发光和表面散射，本章假设无参与介质、忽略波动光学并处于辐射平衡。球形内壁均匀漫反射且自发光的解析例子可为渲染器提供检验。
- 从方向积分转换为表面积积分需考虑可见性与几何换元；路径积分把不同长度的传光路径显式表示出来。细分估计任务时应既不遗漏也不重复，包括镜面和非镜面组合路径；delta 光源或理想镜面需要专门抽样。
- 从相机逐步抽样 BSDF 并追踪相交点可避免大量互不可见的随机顶点路径，另取光源样本可降低寻找发光体的成本；俄罗斯轮盘需正确重加权才不会因随机提前终止引入偏差。随机路径前缀复用造成相关性，但不必然带来偏差。固定路径深度与无偏随机截断不能混为一谈。

### 13.3 A Simple Path Tracer、13.4 A Better Path Tracer（文字和显示代码已读；图表公式待核）

- 分段读完 13.3 约 12,513 字符、13.4 约 31,000 字符及显示代码；图 13.6–13.13、表 13.1 数值及公式待视觉核验。简化实现可切换 BSDF 与均匀方向采样来检查实现，但均匀方向不能正确代表理想镜面这样的 delta 分布；实现的最大深度会截断长路径。
- 更完整的路径追踪用 MIS 结合光源与 BSDF 采样：大光源与光滑 BSDF 的情形往往适合后者，小光源与粗糙 BSDF 往往适合前者；delta 光源等特殊情形需区别处理。路径吞吐量与采样密度共同决定权重，直接照加两种估计会重复计数。
- 俄罗斯轮盘可通过减少无效计算提高效率，但书中明确指出它增加方差；折射进入和离开时的辐亮度缩放需在终止概率计算中考虑，以免过早丢弃后续有贡献的路径。路径正则化在非镜面散射之后增加部分材质粗糙度，降低难抽样光路的噪声，同时改变被估计的场景，属于有偏的质量取舍。

### 第 13 章 Further Reading 与 Exercises

- 已分段读完约 44,586 字符延伸阅读、参考文献列表及约 4,727 字符习题，习题未执行。延伸阅读说明本书的路径正则化是经验性粗化，可能损失能量；还介绍路径引导、光子映射、双向路径追踪和 Metropolis 方法，引用不等于读过这些文献或在线算法实现。
- 第 13 章目录正文和显示代码、延伸阅读及习题文字已覆盖；图 13.1–13.13、表 13.1 数值和数学公式待视觉核验。

### 第 14 章引言及 14.1 The Equation of Transfer（文字和显示代码已读；图公式待核）

- 分段读完 14.1 全节约 24,867 字符及显示代码；图 14.1–14.5、公式均待视觉核验。体传输方程综合吸收、发射和散射；对有限光线，首个表面辐射经介质衰减，再加沿途散射及发射贡献，表面之后不再直接可见。
- 虚散射以 majorant 将不均匀介质转化为可抽样过程；真正吸收、散射和虚散射按概率处理。分段 majorant 可依次取样，函数以回调处理沿射线多个事件并保留迭代状态；第一个波长用于位置抽样而其他波长需要适当处理，不能简单视为每个波长独立采样。
- 广义路径空间同时包含表面、真实体散射、虚散射顶点及对应面积/体积测度，推导将抽样概率与路径贡献配对；由于公式尚未目视，精确数学推导不得据本文字记录宣称已核验。

### 14.2 Volume Scattering Integrators（文字与显示代码已读；图公式待核）

- 分段读完约 56,663 字符文字与显示代码；图 14.6–14.10 和公式待视觉核验。简易体积分器以 delta tracking 进行随机游走，只用一个波长、不直接抽样光源、也不处理有散射的表面，因此有明确适用限制；本节给出复杂体场景测试但不能泛化其误差倍数。
- 完整体路径积分器合并表面和体散射，针对不同波长概率差异使用 MIS；直接光沿阴影射线用 ratio tracking 估计透射率，并与常规路径抽样概率联合加权。内部将概率相对于路径采样概率缩放，有助避免多个极大或极小值连乘造成浮点溢出；并非可忽略各波长差异。
- 光线路径中虚散射事件不计入真实散射深度；在体边界继续跟踪，遇不透明表面则遮挡。书中明确说沿路先算介质可能在随后发现遮挡时浪费计算。

### 14.3 Scattering from Layered Materials（文字与显示代码已读；图公式待核）

- 分段读完全节约 42,064 字符及显示代码，图 14.11–14.22 和公式待视觉核验。分层模型把上下界面和中间介质的散射组合起来，例如清漆覆盖涂料或氧化金属；此 BxDF 假定光从同一点进入和离开，薄层近似才较合理，不能表示一般次表面横向迁移。
- 一维推导要求平行层、横向均匀及边界入射光满足给定条件；具体实现用两个界面、均匀非发光介质和随机游走，支持嵌套表达更多层。f 和 PDF 的随机估算带来额外误差，采样时返回的 PDF 可只是与真实值成比例，MIS 应另求适用的 PDF；书中明确有部分实现片段省略。

### 第 14 章 Further Reading 与 Exercises

- 已读约 37,595 字符延伸阅读及参考文献列表、约 4,375 字符习题；未执行习题。作者指出当前体积分器没有专门抽样体发光的接口，局部明亮发光区域因此可能非常低效；非指数相关介质、连续变化折射率和荧光等需要扩展模型。
- 第 14 章目录正文、页面显示代码、延伸阅读及习题文字已覆盖；图 14.1–14.22 和数学公式待视觉核验。引用的论文和另列在线次表面散射实现未计入已读。

### 第 15 章引言及 15.1 Mapping Path Tracing to the GPU（文字与显示代码已读；图表待核）

- 分段读完引言和 15.1 约 33,785 字符文字及显示代码；图 15.1–15.2、表 15.1–15.2 的部分数值因网页提取缺失，待视觉核验。书中 CPU/GPU 时间和当时仅支持 CUDA 是该书写作时、指定硬件与软件实现的记录，不能作为现今普遍结论。
- GPU 通常依靠大量线程隐藏延迟；线程组分支发散、数据不连续访问、寄存器占用限制和内存带宽都可能降低利用率。单个大型 kernel 和分阶段 wavefront 各有取舍：前者面临分支与资源压力，后者用队列组织相似工作以提高一致性，却要为阶段间读写支付带宽成本。
- 作者的 wavefront 路径把相机射线、相交、介质、材质、发光和阴影等阶段分别组织，部分 kernel 合并以减少内存流量；统一地址和托管内存便利 CPU 初始化/GPU 执行，但不等于无传输成本。

### 15.2 Implementation Foundations（文字与显示代码已读；图待核）

- 分段读完约 25,703 字符文字及显示代码；图 15.3–15.5 待视觉核验。GPU kernel 彼此有指定顺序，但与启动它们的 CPU 异步，CPU 读取最终结果前必须同步；使用托管内存不自动保证结果已经计算完成。
- 将结构数组转换为数组结构（SOA）可使同一线程组读取对应字段时更连续，然而访问不连贯时也可能比原布局更差；作者用生成代码保持访问语法。工作队列支持并行入队，GPU 按最大可能队列量启动线程以免 CPU 回读实际大小造成同步，空闲线程提前退出；性能结论受平台条件影响。

### 15.3 Path Tracer Implementation（页面文字和显示代码已读；图待核）

- 全部约 93,253 字符分段读完；页面最初返回 62,330 字符，后续加载增长，已补读至真实末尾。该节复用图 15.2；公式未视觉核验、书中省略的代码未读。队列按最大活动样本分配可能浪费内存，波前与每条射线深度有区别，跨不影响光的介质边界不增后者。
- 每阶段将相机射线、介质、命中、材质及阴影工作排队；材质和简单/复杂纹理分别特化以节省寄存器与降低发散，但队列读写本身消耗带宽。像素状态保存长时间不用的结果，常用波长则跨队列携带以提高访存一致性。
- 使用近似纹理微分减少射线状态与带宽，在弯曲表面镜面反射/折射后过滤精度可能下降。作者展示的 CPU/GPU 平台代码并非完整代码，也未运行本书代码。

### 11.2 偏差方向公式视觉复核

- 已在原网页目视查看公式 (11.8) 和 Jensen 段落：原文确写“underestimate”，旁边只写期望不等式而未明确方向；依据 e^(-x) 的凸性，其无偏光学厚度估计量指数化后的期望应不小于真实透射率，因此原文低估方向疑似错误。此核查只覆盖该处与邻近公式，不代表本节其余公式已验。

### 第 10 章图像补核（部分）

- 已目视静态图 10.2–10.6、10.8–10.13、10.15、10.17–10.19、10.21–10.22：包括光线微分的切平面构造、参数化球面/咖啡壶纹理、点状和混合纹理、MIP 足迹/EWA 椭圆、法线图与虚拟凹凸几何。已查看两球纹理比较图和凹凸贴图文件本身，但其交互比较各状态尚未全核。
- 10.1、10.7、10.14、10.16、10.20、10.23–10.24 的交互或其余图像仍需逐项核查；第 10 章公式仍待核验。此处仅记录视觉观察，未执行书中代码。

- 图 10.7 两种交互状态已分别载入并目视：使用光线微分时玻璃球及镜面球上的远处纹理更平滑，关闭后出现明显斑点混叠；其余前述缺口仍待核。

- 图 10.1 已目视：相同方格纹理的两个球，左侧不滤波产生强烈错纹，右侧预滤后平滑；每像素只取一个样本是图中条件，并不意味着其他噪声或几何混叠消失。

- 图 10.14 两种交互状态已载入并目视：原始纹理给桌面、纸卷和颜料管带来材质细节；改为平均值后这些细节消失。

- 图 10.16 两球静态比较已目视：三线性滤波较模糊，EWA 在示例各向异性区域保留更多线条。图 10.20 两种交互状态均已目视：单样本的混合红蓝材质有明显斑点，128 样本示例较平滑；该采样数不是普适保证。

- 图 10.23 的无/有凹凸贴图两种状态和图 10.24 的瓷砖灰度图均已目视；凹凸图使瓷砖表面明暗更有起伏，但底层几何不因此改变。至此第 10 章 10.1–10.24 图像均已目视；全部数学公式仍待核。

- 第 10.1 节编号公式 (10.1)–(10.5) 已目视：链式法则把屏幕变化关联到 UV 导数，最小二乘用 AᵀA 求解且依赖矩阵可逆；传输射线微分包含入射方向、法线及折射项变化。此举不代表其余未编号公式或全章其他公式已逐式核完。

- 第 10.2 节编号公式 (10.6)–(10.11) 和 10.5 节编号公式 (10.12) 已目视：映射导数遵循链式法则，球面映射极轴附近分母会退化；凹凸映射按位移函数和法线的导数近似着色微分。编号公式已覆盖到 (10.12)，仍有散布正文中的未编号数学表达式待逐项核对，不能将全章公式标为完成。

### 第 9 章图像补核（部分）

- 已目视 9.14、9.16–9.19：透明机械装置、薄玻璃板内部多次反射、单界面与薄介质反射率曲线、从水下透过 Snell 窗看天空以及折射后立体角变化；9.15 两种交互状态仍待核。公式与其他先前列出缺口仍待核验。

- 图 9.15 两种交互状态已载入并目视：等概率选反射/透射噪点明显，按 Fresnel 贡献选路的示例更平滑。至此 9.14–9.19 图已目视。

- 图 9.20–9.30 静态图已目视：微面倾斜、遮挡/阴影、法线分布和可见微面抽样图、各向异性与各向同性球体；图 9.31 的交互比较及本节公式仍待核。

- 图 9.31 两个交互标签分别查看，均显示两球场景；画面差异在当前视图下不够明显，保留待更高倍率复核，不能视为已完整比较。

- 图 9.33–9.38 已目视：测量设备、采样半球分布、可见法线抽样映射、测得材料显示及渲染球。图 9.37 中小表格精细标签未能充分辨读，需放大复核；本节公式仍待核。

- 图 9.37 已放大复核：两种实测材料在不同入射角下的分布及插值结果可辨，前述标签不清缺口解除。

- 毛发模型图 9.40–9.44、9.46、9.48–9.54 已目视，涵盖纤维截面与方向、毛鳞片近似、反射/透射路径和角度分布曲线；9.39、9.45、9.47、9.55 及本节公式仍待核。图 9.46 与图 9.23 的画面看起来相同，留作原网页版本疑点，不据此作图意推断。

- 图 9.45 三种纵向粗糙度交互状态已目视：低粗糙度头发高光尖锐，中等较柔和，高粗糙度趋于漫散。

- 图 9.47 高、中、低吸收三种交互状态均已目视，示例呈现黑、棕、金发变化；该图只展示给定模型与条件。

- 图 9.55 两种交互状态已目视：金发模型允许 50 次散射时比 3 次明亮，显示浅发多次散射的重要性；不应将这个次数视作通用渲染要求。

- 图 9.39 两种交互状态已目视：同一头发几何，专用毛发 BSDF 与涂层漫反射产生明显不同的明暗与透光效果。9.39–9.55 图像已看过；9.46 原图内容是否正确仍保留疑问，公式未逐项核验。

- 图 9.1 四种散射角分布示意图已目视。

- 图 9.4 两种交互状态均已目视：给定漫反射场景中，余弦加权方向采样比均匀半球采样噪声少；书中误差倍数仅针对该示例。

- 图 9.8 两种交互状态已目视：理想反射与仅透射的龙模型外观不同，后者未计内部和外部反射导致暗区，不能误解为完整玻璃模型。

- 图 9.9 两种交互状态已目视：折射率随波长变化时，透明物件边缘出现彩色分散；恒定折射率示例没有相同色散。屏幕同时目视 Snell 定律编号式 (9.2)，其余公式尚待核。

- 图 9.32 两种交互状态已目视：微面反射的深色龙与微面透射的半透明龙分别展示。

- 习题图 9.56 已目视，展示跨两个介质界面的不同候选路径，用于从费马原理推导 Snell 定律；习题本身未实际求解。

- 表 9.1 已目视：列出可见波段平均折射率示例，如 20°C 水 1.333、玻璃约 1.5–1.6、钻石 2.42；实际值随波长变化，不能把表中数值当恒定普适值。

### 第 11 章图像补核（部分）

- 图 11.1、11.3–11.4、11.6–11.7 已目视：聚光灯穿雾照亮龙及体积阴影、吸收/发射/散射方向示意。图 11.2、11.5、11.8 及其余图仍需核。

- 图 11.9–11.12 已目视：束透射率、云兔在地面投下的阴影、沿路径分段透射率，以及用虚粒子补齐非均匀密度的示意。

- 图 11.13–11.14 已目视：pbrt 相函数的两方向均从散射点向外；Henyey–Greenstein 曲线示意负 g 后向、正 g 前向。图 11.15 交互图待核。

- 图 11.17–11.22 已目视：局部分段 majorant、DDA 穿格、网格分辨率与 CPU/GPU 用时、真实消光与上界比较，以及体发光和 RGB 介质的示例。图 11.16 的交互比较及本章大部分公式仍待核。

- 图 11.2 的浓、稀吸收介质云图均已目视：高密度边界更清晰且更暗，低密度更柔和。

- 图 11.5 发光体积爆炸云示例已目视。

- 图 11.8 两种密度的仅散射、不吸收云图均已目视；与 11.2 中以吸收为主的黑云外观明显不同。

- 图 11.15–11.16 已目视：前后向散射在背光时的外观不同；同样内部介质加上介电表面后出现边界反射。图 11.1–11.22 现均已目视，公式仍未逐项核对。

- 11.2 编号公式 (11.4)–(11.18) 已逐式目视：透射率为光学厚度负指数，沿射线分段相乘；虚散射系数为 majorant 减真实消光，比率追踪连乘虚散射比例，delta tracking 以该比例继续、否则灭绝。这里另发现文句疑似笔误：式 (11.18) 上文将虚散射比称作 Russian roulette “termination probability”，但该式及随后伪代码均以该比为继续概率；不要照搬此措辞。无编号公式和第 11 章其他节公式仍待核。

- 第 11 章其余编号式 (11.1)–(11.3)、(11.19) 已目视：相函数对出射方向归一化，源函数包含体发光及入射散射；g 是按相函数加权的平均余弦。至此本章编号式 (11.1)–(11.19) 均已逐式目视，但未编号行内/陈列式仍未全核，故不能称所有公式完成。

### 第 12 章图像补核（部分）

- 图 12.3–12.12 已目视：点光、聚光、投影和测角光度灯对同一龙模型的效果，聚光内外角、投影几何、方向光强分布。其余 12.1–12.2、12.13–12.33 及公式待核。

- 图 12.1–12.2、12.13–12.14 已目视：按光源方向范围采样、入射方向、远处光源阴影射线外端点以及包围球近似受光面积。

- 图 12.20–12.22 已目视：从室内一点透过门户所见环境方向、两种环境贴图参数化的可见区域、门户坐标系中的角度定义。

- 图 12.23、12.26–12.28、12.32–12.33 已目视：多光源 Zero Day 场景、光源包围盒与角度估计、光源 BVH 概率树。12.15–12.19、12.24–12.25、12.29–12.31 仍待核。

- 图 12.15 大、小圆盘面光源两种状态均已目视：大光源下阴影更柔和，龙的高光也更宽且不突出。

### 第 12 章图片补核（继续）
- 图 12.16 的三个交互画面均已实际查看：蓝色跑车在少数面光源下有较均匀的棚拍反光；正午天光环境贴图带来明亮天空及环境反射；日落贴图则产生粉紫环境色与暖色高光。它们说明照明环境改变同一模型的外观，不构成对所有场景的定量结论。
- 图 12.17 两个交互画面均已查看：正午与日落环境分别以八面体等面积参数化展开，天空在画面中央形成菱形、地面或周围环境分布于外围。日落画面底部在截图中被视窗裁切，整体结构可见，但未宣称逐像素核查。
- 图 12.18–12.19、12.24–12.25、12.29–12.31 的交互画面仍待核；章节中无编号公式和行内公式也未全面视觉核对。
- 图 12.18 三个画面全部核看：均匀采样的龙及背景布满噪点，环境图重要性采样明显清晰，补偿采样进一步改善；图注的 38,000 倍和 1.52 倍均是该场景、每像素 32 样本下的 MSE 对比，不能概括成普遍性能。
- 图 12.19 两个画面全部核看：窗户采样的室内画面比直接环境图采样噪声低；图注给出的 MSE 降低 2.82 倍仅针对所示室内、每像素 16 样本。12.24–12.25、12.29–12.31 仍待核验。
- 图 12.24 双画面对比均匀采光与按功率采样，后者在所示 Zero Day 场景中明显降低噪点；图 12.25 示意主法线方向及法线偏离角、额外发光角的几何含义。
- 图 12.29 双画面说明双面光源的重要性不应重复乘二；图 12.30 双画面显示依位置选择光源可降低双灯示例噪声；图 12.31 双画面比较含 8,878 个面光源的场景。各图图注分别报告 1.42、2.72、2.37 的 MSE 改善倍数，均是对应示例结果，不应当作一般保证。
- 至此第 12 章图 12.1–12.33 均已查看（12.17 日落图底部裁切），公式仍未全面核查；图示覆盖不代表全章数学已核验。

### 第 13 章图示补核（部分）
- 图 13.1–13.3 已查看：分别是入射方向上追踪至另一表面、两表面间的反射几何、相机经桌面和茶杯通往光源的路径及各段几何/散射项。
- 图 13.4 两个交互画面已查看：8192 样本的室内画面平滑，8 样本颗粒明显；图注提醒后者虽看似更暗，两者平均像素值相同，部分极高值无法在印刷中显示。图 13.5 具体标出相机、表面顶点及光源的路径。
- 图 13.6–13.13、表 13.1 和公式仍待视觉核验。
- 图 13.6 的随机游走与简单路径追踪两个画面均已查看，后者噪声显著较少。直接看图注核实：所示 64 样本例子 MSE 降低 101 倍、耗时增加 7.8 倍、蒙特卡洛效率提高 12.8 倍；网页无障碍文本误把 7.8 读作 12.8，数值以视觉呈现为准，不能推广到其他场景。
- 图 13.7 的两个交互画面、13.8–13.12 静图和 13.13 的两个交互画面已查看。13.8 对比 BSDF、光源、MIS 采样在不同粗糙度和光源尺寸下的噪声；13.9 是单面光源交点误差的示意；13.11 说明透射折射率缩放影响俄罗斯轮盘，13.12–13.13 则显示间接光导致的亮点，以及路径正则化减少亮点但可能改变材质外观的权衡。
- 表 13.1 已视觉核读：相对不使用俄罗斯轮盘，四个示例的 MSE/耗时/效率依次为 Kroken 1.31/0.261/2.92、Watercolor 1.19/0.187/4.51、San Miguel 1.00/0.239/4.17、BMW M6 1.00/0.801/1.25。它展示了具体场景中的效率权衡，并非效率保证。
- 第 13 章图 13.1–13.13 和表 13.1 均已查看；数学公式尚未系统视觉核验。图 13.7 双画面的差异在当前缩放下并不十分明显，不从画面猜测量化倍数。

### 第 14 章图示补核（部分）
- 图 14.1–14.5 均已视觉核查：参与介质中的沿途增量与衰减、有限光线末端表面项、分段常数上界对应分段线性光学厚度及连续透射率、采样点之间的透射率，以及含真实/空散射顶点的路径示意。
- 图 14.6–14.22 和公式尚待视觉核验。
- 图 14.6–14.10 已查看：爆炸体积的简单追踪图有稀疏噪点；14.7 的两幅交互图表明光谱 MIS 减少彩色烟雾噪声，图注的 149 倍是该场景结果；14.8 示意阴影光线上的比率追踪样本；14.9–14.10 分别为灯泡内火焰和水中颜料的体积渲染。
- 图 14.11–14.22 已核看：11–16 描述层界面、单维传输与虚拟光源；17 的三张金龙比较不同介质厚度，18–21 显示上下界面、路径贡献与概率密度；22 的三张蓝龙展示平滑/粗糙透明涂层改变高光与饱和度。
- 至此第 14 章图 14.1–14.22 已查看；公式尚未系统视觉核验。全部截图已删除。

### 第 15 章 Further Reading 与 Exercises
- 已分段读完 Further Reading 全文及参考文献（约 14,613 字符）和 Exercises 全文（约 6,839 字符）；未打开或读完所引独立论文。延伸阅读讨论波前架构、线程重排/压紧与路径再生、光线一致性、GPU 加速结构构造、有限片上存储、编译期多态和光追硬件；书中关于 Turing 的历史表述反映出版时语境。
- 八道练习探究 AOS/SOA 与波长传输带宽、分离光源采样、光线微分与过滤、路径再生、CPU 队列大小与 SIMD、比较 GPU 原生光追 API；均为研究任务，未执行或测性能。第 15 章网页正文、显示代码、延伸阅读和习题文字已覆盖；图 15.1–15.5、表 15.1–15.2 与数学公式仍待核验。
- 第 15 章图 15.1–15.5 均已视觉查看：室内基准场景、波前核与队列流程（省略次表面散射核）、CPU/GPU 同步与异步、结构数组布局和线程访问连续性。
- 表 15.1–15.2 已视觉查看，是写作时的 AMD 3970x 与 NVIDIA RTX 3090 示例而非当代普遍规格；前者列 32 与 82 个处理单元、3.8 与 36 TFLOPS，以及约 100 与 936 GiB/s 带宽。表 15.2 部分行标题网页显示为不完整的“thread”，不对其含义作猜测；其余线程、寄存器及缓存数值以原表为准。公式仍待系统核查。

### 第 16 章引言与 16.1（文字已读；图与嵌入数值待核）
- 已读引言与 16.1 页面文字（约 5,693 字符）：路径追踪自初版已有，第三版才成为默认；采样改进及硬件发展改变了算法取舍。第一版约 2 万行、第四版约 6 万行，增加功能也使比较不能单独归因于算法复杂性。
- 作者以同一汽车场景比较第 1 与第 4 版算法，提醒材质模型变化会造成画面差异；亦比较旧笔记本、32 核 CPU 和 GPU 的历史性能。图 16.1 四个交互画面以及文中被文本提取遗漏的倍率未核，不作具体数字结论。其他 16 章各节尚未读。
- 16.2 Design Alternatives 页面约 18,217 字符已分段读完：内存不足时压缩、按需加载和缓存几何，必要时重排光线；Manuka 预着色微多边形可复用昂贵着色，但可能浪费被遮挡区域的预处理并延迟首帧；SIMD 光线包依赖相干性，不相干时可转用单光线对多个包围盒求交或重排；交互/动画依赖射线预算、降噪与跨帧复用；OptiX 运行时编译及场景特化可消去未使用代码。未读所引论文，相关提速不作普遍保证。
- 16.3–16.5 的网页可见文字及 Further Reading 参考目录已逐段读完：逆向渲染由图像推测场景，亮点可能由材质、形状或光照多种原因造成，需处理不适定性、初值及正则化；作者以其写作时点讨论可微渲染与机器学习，观点不得说成今日全面综述。16.4–16.5 讨论未来算法、GPU 光追及 pbrt 的教学和研究影响。
- 16.3 的在线页面在梯度公式后仅出现简短占位句，机器学习小节也只有一句文字和图 16.2，不能据此声称纸本对应章节完整；公式 16.1–16.4 与图 16.1、16.2 的交互画面待核。Further Reading 是参考目录，所列论文未逐篇阅读；附录 A–C 及总索引仍未读。
- **更正前述 16.3 覆盖判断**：页面异步加载后文字由约 6,446 增至 27,807 字符；已补读此前缺失的 5,500 字符以后全部内容。页面并非只有占位句。作者详述可见性边缘带来的导数不连续、反向模式和存储/重算代价、辐射反向传播和路径重放，以及学习型数据结构、NeRF、神经降噪与图像合成；这些是第四版写作时的研究脉络。图 16.2 与公式仍待核验。
- 图 16.1 四个画面已看：各版高样本参考与 16 样本图对比，第四版低样本噪声较小且材质外观有所不同。视觉核对该例的原文数值：第四版耗时 1.47 倍，MSE 改善超过 4.42 倍，效率改善 3.05 倍；均为指定比较，并非所有场景结论。
- 图 16.2 四个画面已看：32 样本噪声图、反照率和法线特征缓冲、OptiX 神经降噪结果；截图各自下缘裁切，但主要示例差异可见。16.3 公式及第 16 章其他嵌入数值仍待核，勿称完整数学核验。

### 附录 A 引言与 A.1（网页文字和显示代码已读；图表公式待核）
- 已读附录 A 引言及 A.1 约 11,596 字符，含页面显示代码。别名法先均匀选桶，再按桶内阈值选择该结果或别名；预处理将概率高低项配对，留意累积权重时的精度和浮点余项处理。页面明确省略处理剩余工作项的代码片段；代码未执行。
- 表 A.1 数字及图 A.1、复杂度和其他数学表达因文字抽取遗漏仍待视觉核验。A.2–A.5、习题与延伸阅读尚未读。
- A.2 Reservoir Sampling 网页约 6,507 字符文字与显示代码已读：单遍保留样本，无权重时第 n 个候选以 1/n 概率替换；加权版本按当前权重除以累计权重替换，也可以按各自总权重合并样本池。零总权重时需先检查 HasSample；回调版本内部片段网页未展示，代码未运行。抽取遗漏的行内公式及基础算法伪代码图尚待视觉核对。
- A.3 The Rejection Method 网页约 3,955 字符文字与显示代码已读：用可直接采样且覆盖目标函数的上界分布生成候选，按条件接受；单位圆从外接正方形采样并舍弃圆外点，维度提高时效率恶化。书中指出它可辅助调试但当前 pbrt 蒙特卡洛实现未采用；图 A.2–A.3、伪代码及数学表达仍待视觉核验。
- A.4 Sampling 1D Functions 页面文字及显示代码约 18,874 字符已分段读完：帐篷分布保持单调映射，指数采样避免对零取对数；高斯可由逆误差函数或 Box–Muller 变换生成；logistic 可截断重归一化，smoothstep 可结合牛顿法与二分求逆；分段常数函数预先构建 CDF 并二分，零函数使用均匀 CDF。图 A.4–A.5 与绝大部分公式待核。
- **原网页疑似代码错误，未运行，需独立核查**：A.4.3 `SampleTwoNormal()` 显示 `sqrt(r2 * cos(...))` 与 `sqrt(r2 * sin(...))`；按 Box–Muller 极坐标变换应为 `sqrt(r2) * cos(...)` 与 `sqrt(r2) * sin(...)`，网页写法还可能对负值开方。A.4.6 `InvertSmoothStepSample()` 的 lambda 捕获外层 t 而不使用参数 x，导致 P(a)、P(b) 相同并出现零分母。不要将这些片段当作已验证可执行实现。
- A.5 Sampling Multidimensional Functions 页面约 34,347 字符文字和显示代码已连续分段读完：圆盘均匀采样不能均匀取半径，极坐标要对均匀变量取平方根，同心映射更利于保持分层紧凑；球、半球与圆锥方向 PDF 采用立体角测度，Malley 投影生成余弦加权半球方向；二维分段常数分布先抽边缘再抽条件分布；积分图支持矩形窗口积分，供窗口化环境光采样。零窗口返回无样本，精度误差和退化边界需处理。图 A.6–A.14 与全部未抽取的数学表达待核，代码未执行。
- 附录 A Further Reading（约 8,341 字符）和三道 Exercises（约 1,462 字符）文字已读，涉及拒绝采样、别名法、储水池采样历史，采样表加速及对加权储水池合并、压缩 CDF、窗口积分的练习；引用论文未读、练习未执行。附录 A 页面文字和显示代码覆盖完成，图 A.1–A.14、表 A.1 与数学/伪代码图尚待核验。
- 已视觉查看表 A.1、图 A.1–A.5：表中四项概率为 1/2、1/4、1/8、1/8，各桶 q 分别为 1、0.5、0.5、0.5；其他图解释拒绝采样上界、圆盘舍弃圆外点、logistic/高斯曲线以及分段常数与累计曲线。图 A.5 右图纵轴终点看似标为 2 而非归一化 CDF 的 1，或为示意误标；记录存疑，不据此声称数学已核验。
- 图 A.6–A.14 已视觉查看：圆盘半径错误采样导致中心聚集，对比同心映射；Malley 投影；环境图的行边缘分布与行内条件分布；积分图构造、存储位置及矩形求和的容斥。至此附录 A 图 A.1–A.14 和表 A.1 已看，伪代码图、公式仍未系统核验。

### 附录 B 引言与 B.1（文字和显示代码已读）
- 已读引言及 B.1 约 2,941 字符：通用基础设施包括数学、错误报告、内存及 CPU 并行；选项分成 CPU/GPU 共享的 BasicPBRTOptions 与含场景处理字符串的 PBRTOptions。初始化须先于使用其他接口，结束后清理，CPU/GPU 通过各自可访问的选项副本获取设置；随机种子用于控制独立图像。显示代码只读未运行；书中明确 PBRTOptions 细节未展示。B.2–B.7 未读。
- B.2 Mathematical Infrastructure 已开始，当前仅连续读取网页字符 0–8,000（总长度当时约 42,151），涉及质数表、Clamp/Mod、常量、SmoothStep、数值安全的平方根和反三角函数、Horner 多项式及对数。其后尚未读；代码未执行，数学公式/图未核。注意网页给出的 Float Mod 实现直接使用 fmod，不能不加条件地沿用整数 Mod 的非负余数说明。
- B.2 已续读至末：网页异步完整加载后长度约 64,050 字符，先前 42,151 只是部分长度；连续分段覆盖其余文字与显示代码。涵盖快速指数近似、特殊函数和区间搜索、位操作与 Morton 编码、哈希与伪随机置换、FMA 补偿计算、牛顿-二分求根、Welford 在线方差、矩阵、Bézier 曲线、PCG 随机数与区间运算。Newton-bisection 收敛表述依赖括住根且端点异号等条件；方差合并与部分实现被作者省略，代码未运行。图 B.1–B.5、被抽取遗漏的公式尚待视觉核验。
- B.3 User Interaction 约 24,275 字符文字和显示代码已连续分段读完：文件与 gzip 读取、UTF-8 字节与码点的区别及 Windows UTF-16 转换、格式化、面向用户的警告与面向开发者的日志/断言、显示服务器与 CPU/GPU 异步进度。用户输入错误与实现内部断言应分开报告；代码未执行，嵌入式公式/字节数值仍待核对。
- B.4 Containers and Memory Management 已开始，当前仅读网页字符 0–8,000，尚未读余下部分；包括短向量内联存储、自定义 CPU/GPU 哈希表、二维数组和只读对象驻留去重。后续内容和动态加载长度尚待确认。
- B.4 后续至网页末已分段读完（稳定长度约 26,761 字符）：类型包与标签指针在编译期列出可派发类型，限制运行时新增类型；三维采样网格用三线性插值；每线程 ScratchBuffer 批量管理短命对象，扩容旧块保留到 Reset，Reset 不调用对象析构函数。未运行代码，书中省略部分实现及图文公式边界不变。
- B.5 Images 已开始，仅连续读网页字符 0–8,000；当前初次加载约 40,773 字符，后续和最终加载长度待核。已读 Image 存储 U256、半精度或单精度通道，像素与通道交错布局，越界可使用黑色、夹取、重复或八面体球面映射；后文尚未读。
- B.5 后续已连续分段读至末（动态加载后稳定约 44,900 字符）：图像通道与双线性查值、裁切与误差度量、OpenEXR/PFM 高动态范围读写、可分离滤波上采样、逐级盒滤波金字塔，以及线性/sRGB 编码和解码。代码未运行；图 B.6–B.7 和抽取遗漏的颜色传递函数等公式待视觉核验。
- B.6 Parallelism 正在读，已覆盖正文字符 0–15,800；加载后总长度约 45,367，后续尚未读。已读串行阶段限制、互斥与原子操作、缓存一致性。注意书中树节点例子单次使用 compare_exchange_weak 后即断言节点非空，但 weak 允许伪失败，因此这个例子不能作为已验证的正确实现；同时“std::atomic 不能用于浮点”是书中表述，受 C++ 标准版本影响，不应当作现代 C++ 普遍结论。代码未运行。
- B.6 后续至末已分段读完，页面稳定约 45,367 字符：MESI 与伪共享、线程池互斥和条件变量、分块并行循环、异步任务等待时协助其他工作、按线程分配对象。已完成仅表示网页文字和显示代码覆盖；Amdahl 公式等图片数学仍待核，代码未执行。
- B.7 Statistics 网页约 9,168 字符已分段读完：CPU 统计使用每线程计数再合并，避免高频争用；可统计计数、分布和逐像素路径长度，图 B.8 待看。Further Reading 约 8,999 字符与四道 Exercises 约 1,964 字符已读，涉及数值算法、Unicode、颜色、并行、MIP 地图和 GPU 统计；参考文献未逐篇阅读、习题未做。
- 附录 B 网页正文及显示代码、延伸阅读与习题文字已覆盖；图 B.1–B.8 与数学/图片文字仍待视觉核验，代码未运行。
- 附录 B 图 B.1–B.8 已视觉查看：前三图示 Morton 编码位扩展与交错，B.4 对比牛顿法发散与二分保底，B.5 表示 Bézier 子曲线控制点，B.6–B.7 说明图像重采样与连续/离散坐标，B.8 显示逐像素平均路径长度及 0–5 色标。图示已看不代表公式完整核验。

### 附录 C 引言与 C.1（网页文字与显示代码已读）
- 引言解释场景描述的解析、BasicSceneBuilder 状态/实体构造和 BasicScene 对象创建三阶段；CPU 几何使用第 7 章结构，GPU 则转换为对应光追 API 表示。
- C.1 Tokenizing and Parsing 约 6,769 字符已读：解析结果通过 ParserTarget 回调传递，FileLoc 提供错误位置；字符串、方括号数组、井号注释构成语法。参数合法性由后续阶段检查，作者为大型场景加载性能以手写解析器取代旧版 flex/bison。书中明确未收 tokenizer 细节；代码未运行。C.2–C.4、延伸阅读和习题未读。
- C.2 Managing the Scene Description 已开始，当前只读字符 0–8,000；初始长度约 24,283，后续及最终加载长度待核。BasicSceneBuilder 维护材质、变换、色彩空间和介质等状态；Import 使用状态副本并可并行解析；WorldBegin 划分全局选项和场景实体。其余未读。
- C.2 后续已连续分段读完，动态加载后约 30,646 字符：参数字典按名称与类型取值并报告未用项；成对变换支持动画；AttributeBegin/End 保存和恢复状态；WorldBegin 确定相机等全局选项，再交给 BasicScene，具名介质可及早创建。示例代码未运行，书中省略各实体与部分实现。
- C.3（约 9,944 字符）与 C.4（约 1,395 字符）已读：BasicScene 在解析期间异步创建采样器、相机和介质等，延迟等待结果并避免多次加载相同图像；新增类型须加入构建、标签类型列表和工厂分派。作者称复杂场景启动可比旧版快约四倍，属于其测试经验而非保证。
- Further Reading（约 1,785 字符）和四道 Exercises（约 4,886 字符）已读，讨论 PLY、RenderMan、USD 与解析、动画和场景复用等练习；引用资料未逐项阅读、练习未做。附录 C 网页文字及显示代码已覆盖；代码未执行，网页是否遗漏数学图片及插图仍待核查。
- 图 1.11 补核：Whitted 光追画面已看（镜面玻璃球及硬黑影），SPPM 对照在页面连续刷新截图时仍显示 Downloading，尚未读到，不计为完成；图 1.19–1.20 仍待核。
- 图 1.11 的 SPPM 对照随后加载完成并已查看：透过球体聚焦在地面产生亮斑，和 Whitted 图中的黑影明显不同；此前下载中状态已解除。
- 图 1.19 已看：高样本随机游走的水彩室内仍有噪声且桌上镜面玻璃呈黑色；图 1.20 随机游走画面已看，PathIntegrator 对照仍在加载，尚待核。
- 图 1.20 图注的例子数值已目视核对：同为每像素 32 样本，PathIntegrator 的均方误差降低 54.5 倍；该倍率只针对图示场景，图像对照尚在加载。
- 图 1.20 PathIntegrator 对照后来加载完成，已见其噪声较少；至此第一章图 1.1–1.22 均已看，图 1.19 与 1.20 的画面有视窗裁切，公式仍未全部视觉核验。
- 第 2 章图 2.1 的随机与分层采样兔子对照、图 2.2 的窄高斯/近似 PDF/样本示意均已看。2.1 图像下部有视窗裁切；两幅图以外的图和全章公式仍待核。
- 图 2.3–2.5 已视觉核看：四离散事件的概率质量、累积分布，以及从均匀样本反查对应事件。至此第 2 章已发现图 2.1–2.5 均已查看，尚需进一步确认其他页面无漏图并核算公式。
- 图 6.16 已重新核验：实际是单张静图而非交互对照，原记录“对照待核”更正；图注视觉读得该例 MSE 降低 3.86 倍，只适用于此示例。图 6.28 色条边缘仍待复核。
- 图 6.28 色条已补核，刻度 0.2–0.9，图中微分面积在参数域随纵向变化明显；双线性拟合只是低误差近似，并非严格相等。
- 图 8.17 色条已补核，刻度 0–2；图显示抖动与泊松圆盘采样的二维功率谱，后者低频暗区更宽并出现同心振荡；不能仅凭观感断言数值积分误差必然更低。
- 图 8.23 三个交互画面已看：失焦紫球的独立采样比等样本分层采样噪声更大；图 8.25 四画面已看：棋盘规则单样本出现远处混叠，抖动转成噪声，四样本优于单样本但未达高样本参考。所有结论限于图示条件。
- 图 8.38 两个交互画面已看：同一 MSE 下 ZSobol 的误差形态比 Padded Sobol 更细；8.45 五个采样器的失焦紫球画面均看，图注所列归一化 MSE 1、1.44、0.96、0.64、0.84 只对应这一场景和每像素 16 样本，不能据此对所有场景排序。
- 图 8.48 的 box、Gaussian、Mitchell–Netravali 三画面已核看：前者金色边缘锯齿明显，Gaussian 更柔，Mitchell 较锐；这是该场景的重建取舍，不代表存在适用于所有场景的最佳滤波器。第 8 章先前列出的交互图缺口已补，表 8.1–8.3 的公式及全章公式仍待核验。
- 图 9.31 两种采样对照已复核：完整微面分布版本的前景噪点更重，可见微面采样更均匀；区别在此次较大画面可见。图像下缘仍由视窗裁切，图 9.46 的原网页疑点尚未解决。
- 图 7.12 色条补核：BVH 节点访问图刻度 0、100、200，三角形相交测试图刻度 0、5、10、15；场景中几何复杂和轴对齐包围盒不贴合的区域可引起较多访问或测试。
- 图 4.31 色条已补核：三个多项式系数的量级分别约 10⁻⁴、1、10²；图中在 sRGB 色域内出现变化较快的边界，并按最大 RGB 分量划分区域。色条是该图系数的视觉范围，不表示所有色彩模型共有范围。

### 第 16 章带编号公式视觉补核
已查看 16.1–16.4：逆渲染以场景参数最小化图像损失；梯度法需初值且可能不收敛到全局最优。16.4 讨论可见性引起的不连续使直接交换积分与微分通常失效，需要考虑随参数移动的边界。注意网页 16.2 写梯度下降减去导数，而 16.3 定义 δ 为损失 Jacobian 乘渲染 Jacobian 后却写加上 αδ；相邻文字亦称正损失导数对应增加像素会降低损失。按所显示定义这些符号看似不一致，留待核查，不应未经说明照搬。未核全章无编号公式。

### 第 3 章图示补核（进行中）
- 已逐图查看 3.12–3.24：圆周/球面所截取的角度与立体角、球面三角形与角坐标、八面体到正方形展开及等面积映射、方向锥和包围球的切线锥、两个方向锥的包含与合并几何。图中的箭头、角度和坐标作为前述文字的几何背景；图 3.1–3.11、3.25–3.28 以及数学公式仍待视觉核验。
- 图 3.25–3.28 已查看：点平移、坐标轴旋转、绕任意轴旋转的向量分解、相机朝向和 up 向量。尚缺图 3.1–3.11 与数学公式的视觉核验。
- 图 3.1–3.11 已查看：不同坐标框架下的点与坐标系手性，向量加减、投影和叉积，点加向量、射线表示，包围盒两端点、相交区域与边界。至此第 3 章图 3.1–3.28 均已视觉查看；数学公式未系统核验，因此仍不能称全章图文公式通读。
- 复查第 2 章各小节及延伸阅读、习题页的图片清单：除章首页图 2.1 和此前已查看的 2.2–2.5 外，未发现其他正文图；2.1 的底部此前截图仍裁切，全章公式尚未逐项视觉核验。
- 第 2.1 节编号公式 2.1–2.11 已视觉查看：条件概率与离散抽样、CDF、期望及线性性、均匀和一般密度下的 Monte Carlo 估计、方差及其独立性条件与样本方差。一般密度必须覆盖被积函数非零区域，样本方差带 n−1 修正；未将单次样本方差当作真实方差保证。2.2–2.4 公式及 2.1 未编号公式尚未系统核完。
- 第 2.2 节编号公式 2.12–2.18 已视觉查看：按体积比例分配样本的分层方差比较，多重重要性采样的权重、balance/power heuristic、单样本模型，以及拆分样本积分。分层方差比较以文中假设的样本分配为条件；MIS 要求各权重在被积函数非零处合计为一、密度为零处相应权重为零。俄罗斯轮盘可能增加方差，但节省计算后仍可能提高效率。其余无编号公式及后两节公式待核。
- 第 2.3–2.4 节编号公式 2.19–2.25 已视觉查看：反查离散 CDF 与未归一化权重；双射变换的密度按 Jacobian 行列式绝对值换算，极坐标和球坐标分别出现 r 与 r²sinθ；边缘密度和条件密度用于非独立多维分布采样，双线性例子按四角权重插值。至此 2.1–2.25 所有编号公式已看；无编号公式尚未系统视觉核验，图 2.1 底部裁切未排除。
- 图 2.1 两种抽样画面底部已补看，覆盖先前截图裁切区域；分层示例的颗粒较少。第 2 章编号图 2.1–2.5 均已查看，但无编号公式依然未全部核验。
- 第 3 章编号公式 3.1–3.10 已视觉查看：点积/叉积、归一化方向的正交投影、射线参数式、球面角盈余及稳定面积式、球坐标转换、等面积半球映射和两次 Householder 反射。反向球坐标实现用 atan2 处理象限，单位长度及退化情形不能忽略。无编号公式和推导仍未逐项视觉核验。

### 第 6 章编号公式视觉补核（进行中）
- 球面部分 6.1–6.4 已看：球坐标及截断球面的纹理参数、射线与球相交的二次方程系数、球外参考点张角；最后的锥采样公式适用于参考点位于球外。后续编号式和无编号推导尚待核验。
- 三角网格编号公式 6.5–6.10 已视觉查看：带符号边函数、零点简化、纹理参数矩阵求逆、球面三角形余弦定律与均匀球面采样。注意图 6.14 的图示和正文对有向边左右两侧的正负号描述互相矛盾（图示标右正、图注标左正、紧邻正文又标右正）；按式 6.5 的通常二维坐标约定应为左正。此处保留源文不一致供后续核对，勿不加限定地转述方向。
- 编号公式 6.11–6.16 已看：双线性四顶点插值与参数曲面面积、偏导，固定参数的直线、两直线距离及三次 Bézier 曲线。一般曲面面积此处用 3×3 数值近似；曲线经过首末控制点，不应说经过全部四点。6.8 节的浮点误差编号公式仍待核验。
- 第 6.8 节编号公式 6.17–6.32 已视觉查看：单精度指数与间距、舍入和误差传播、球判别式重写、三角形边界稳健性、交点与变换的误差界。Higham 界需 nε<1；文中明确指出投影矩阵且齐次 w≠1 时所示变换误差代码有缺陷。至此 6.1–6.32 的编号式均已看；第 6 章大量无编号推导与习题公式未逐项视觉核验，不称公式通读完成。

### 第 7 章编号公式视觉补核
- 本章页面仅发现编号式 7.1，已视觉核读：SAH 估计分裂节点遍历成本与按射线进入概率加权的图元求交成本；作者为了实现简化假设各图元求交成本相同。面积比推导依赖凸体包含关系及均匀随机射线模型，不是任意场景的实际耗时保证。未编号公式和习题公式尚待逐项核验。

### 第 4 章编号公式视觉补核（进行中）
- 4.1–4.6 已看：辐照度面积积分、点光源方向强度、辐亮度按投影面积和立体角定义、表面两侧单侧极限、光谱积分及按视觉灵敏度加权亮度。本书入射与出射方向都从表面指向外，且辐亮度沿射线保持不变的陈述限于空旷无介质情形；余下公式待核。
- 4.7–4.16 已看：辐照度与辐亮度的方向积分及立体角/面积换元、BRDF 和半球反射率、BSDF 散射方程，以及涉及入射和出射不同位置的 BSSRDF。能量约束作用于加权积分，单个 BRDF 值并不必然小于 1；BSSRDF 是空间及方向积分，勿当作单点反射。
- 4.17–4.26 已看：黑体光谱、热平衡下 Kirchhoff 关系、Stefan–Boltzmann 与 Wien 定律、独立方向/波长的 Monte Carlo 估计、XYZ 匹配曲线和 RGB 转换、受限反射光谱构造。热平衡假设和黑体适用范围不可省略，色彩匹配相同不意味着原始光谱唯一。第 4 章所有编号式 4.1–4.26 均已视觉查看；无编号推导和习题公式仍待核验。

### 第 5 章编号公式视觉补核
- 5.1–5.13 已看：薄透镜成像与焦平面、传感器的方向/时间/面积积分、光谱响应和相机 RGB 到 XYZ 的拟合、波长抽样、滤波像素估计。镜头/胶片平行的几何假设产生 cos⁴θ 项；实际滤波可有负瓣，因此采样与带权归一化须区分。其他无编号推导和习题公式尚待逐项视觉核验。

### 第 1 章编号公式视觉补核
- 编号式 1.1–1.2 已视觉查看：出射辐亮度为自发光与全方向散射积分之和，示例随机游走用球面均匀方向概率密度 1/(4π) 构造单样本估计。随机估计不是对单个样本精确求解；无编号公式仍待核，图 1.19–1.20 的视窗裁切缺口尚存。

### 第 12 章编号公式视觉补核
- 本章编号式 12.1–12.2 已看：门户坐标用两个角度将可见区域整形成矩形；光源求和可按选中概率倒数加权估计，条件是每个非零贡献的概率为正。其他无编号公式和习题公式待核；图 12.17 下部仍有裁切。
- 图 12.17 日落环境图此前裁切的下部已补看：等面积八面体映射画面下角为道路和地平线。此前已看上部及正午画面；该图裁切缺口解除。
- 图 1.19 与 1.20 原先裁切的下部已补看，1.20 包括随机游走和 PathIntegrator 两种版本；相同场景中的柜子与地板区域前者噪声明显较多。图注中 54.5 倍 MSE 改善仅为该示例。

### 第 13 章编号公式视觉补核
- 13.1–13.10 已看：无参与介质条件下的光传输方程、表面几何与可见性项、路径积分及 throughput、逐顶点随机采样、光源抽样概率以及 MIS 估计。重复使用顶点带来样本关联，但不必然导致偏差；几何换元的面积与立体角密度不能混用。无编号推导和习题公式仍待核。

### 第 15 章公式清单核对
- 本章引言及各节、延伸阅读和习题页面的编号公式锚点清单中未发现编号式；这不代表页面没有无编号数学表达式或习题公式，后者尚未系统视觉核验。

### 第 14 章编号公式视觉补核（进行中）
- 14.1–14.19 已看：传输微分方程与有限射线边界、空碰撞扩展及上界透射率、路径空间测度与体路径估计。空碰撞上界应非负且不低于真实消光，初始推导假定固定上界；后文才处理分段上界。
- 两处源页疑点保留待核：14.7 的表面项写 L_o(p_s, ω)，而此前 14.2 与 14.3 均为 L_o(p_s, −ω)，方向符号似不一致；14.8 在第二段及后续段式中除了对应分段的系数，还乘前段的 σ_majorant，和前述分段积分原式直接展开及量纲似不一致。未独立完成严格推导，不能断言结论或照搬。
- 14.20 及之后编号式、无编号式和习题公式仍待核。
- 14.20–14.29 已视觉查看：光谱 MIS、路径与光源采样的概率、重缩放概率避免浮点溢出以及介质发射的加权估计；跨波长的平均权重并非简单逐通道约掉因子。14.30 之后、无编号式及习题公式尚待核。
- 14.30–14.38 已视觉查看：均匀层介质的透射率与一维传输、无体发光/消光系数不随波长变化的分层材质简化、虚拟方向光源、界面散射和多重重要性抽样估计 PDF。至此第 14 章编号公式 14.1–14.38 均已看；推导中大量无编号式与习题公式仍未逐项视觉核验，前述 14.7 和 14.8 疑点也未解决。

### 第 8 章表格补核
- 表 8.1 已视觉查看箱形/sinc、高斯/高斯、常量/delta、余弦/平移 delta 及梳状分布对；傅里叶变换的 2π 和归一化约定须与公式 8.1–8.2 一起使用。表中梳状函数前系数与通常缩放约定看似需复核，不直接据此断言换元系数。
- 表 8.2 已核 0–5 的二进制位反转样例（0、1/2、1/4、3/4、1/8、5/8）；表 8.3 逐行查看了 0–12 的二维 Halton 坐标及放大为 2×3 像素后的坐标，体现同一全局序列到像素内样本的逆映射。正文无编号式和习题公式仍待核。
- 图 16.2 的 32 样本噪声图下缘已补看；其余三幅下缘在本轮切换时显示灰色未加载，仍保留裁切缺口。
- 第 8 章编号式 8.1–8.7 已视觉查看：傅里叶分析与合成、乘积/卷积对偶、理想 sinc 重建、抖动采样及功率谱。理想精确重建需带限信号和足够高的规则采样率，sinc 无限支撑限制实际实现。8.5 的 sinc 缩放记法与表 8.1 梳状函数归一化一样有待独立复核，不直接照搬；8.8 以后尚未视觉核验。
- 编号式 8.8–8.16 已视觉查看：傅里叶级数分析、Monte Carlo 误差与功率谱、点集 discrepancy、低差异序列与 Koksma–Hlawka 上界。该界还依赖被积函数变化量，低 discrepancy 并不保证任意问题都快速收敛。源页 8.8 分析系数与 8.9 合成式指数均为负号，按通常互逆约定后者似应为正；8.11 左侧绝对值到最后求和也似缺绝对值。作为疑点记存，未独立证明全部推导。
- 8.17–8.27 已视觉查看：抖动分层的 discrepancy、Halton 基数反转与像素索引同余、Sobol 二进制生成矩阵/异或、截断高斯与窗化 sinc。图示和编号式已核，但大量无编号推导、习题公式与 8.5、8.9、8.11 的源文疑点未解决，不能称全章数学核完。

### 第 9 章编号公式视觉补核（进行中）
- 9.1–9.7 已看：镜面方向、Snell 折射、介质折射率比与全反射、两种偏振的 Fresnel 振幅。无偏振光功率反射率是相应振幅平方的平均；折射率比方向和法线约定需一致。
- 源页两处待核：图 9.6 图注把垂直于法线的分量写成 sinθ·n，方向上似与图及后续 ω−ω_parallel 冲突；9.3 将 η 定义为 η_t/η_i，而 9.5 后的临界角文字却写 arcsin(1/η)，在低折射率目标介质时似与 η<1 相矛盾，应结合式 9.5 和实际方向约定复核。勿未经核查照搬。后续编号式尚未全部看。
- 9.8–9.13 已看：理想导体镜面 delta 表达式、忽略内部横向位移的薄介质多次反射、折射时辐亮度与折射率平方关系及 BTDF 非对称性。文中该亮度推导暂假设全部入射能量透射；薄介质表达也依赖空间位移可忽略等近似。
- 9.14–9.33 已视觉查看：微表面法线分布归一化、Trowbridge–Reitz 分布、Smith 遮蔽近似及相关遮蔽、可见法线采样、半角映射 Jacobian 和 Torrance–Sparrow 反射模型。遮蔽模型使用特定统计假设，法线分布与采样方向分布需经 Jacobian 转换；不可把不同微表面统计模型视作完全相同。
- 9.34–9.50 已视觉查看：粗糙透射的广义半角和密度换元、实测 BRDF 的重参数化、毛发多路径散射与吸收。实测模型只是以微表面模型引导采样，材料无需完全符合该模型；毛发纵向分布是匹配测量的模型，并非完整物理推导。
- 源页 9.36 前后等号的分子分别出现 |ω_i·ω_m| 和 |ω_o·ω_m|，而两者一般不同；后续代码使用前者。9.39 分子可见重复的可见法线分布因子，与邻近推导亦似不一致。保留为需要独立复核的疑点。至此 9.1–9.50 编号式均已看，但无编号推导、习题公式和先前图 9.46 资源疑点仍未处理完。

### 附录 A 公式补核（部分）
- 已视觉查看 A.4–A.5 页面 11 个公式锚点，涵盖指数分布 CDF/反函数、高斯与 logistic、截断重归一化、分段函数积分、均匀半球、二维边缘/条件密度和求和面积表。当前网页这些不同式子均显示编号 A.17，显然不能仅凭编号判断覆盖；此处按锚点名称统计。附录其余无编号推导和习题公式仍未系统核验，先前记录的两个示例代码疑点未解决。
- 图 16.2 的反照率、法线及去噪三幅底部随后加载完成并补看；连同此前的噪声图，四幅裁切缺口现已解除。图中去噪后的画面较平滑，此例使用 OptiX 7.3，不能推断所有场景都不会损失细节。
- 图 9.31 的两种采样画面底部已补看；本例可见法线采样的前景颗粒更少。此前视窗裁切缺口解除，图 9.46 的资源疑点不受影响。

### 当前覆盖和使用边界（汇总，以本条为准）
- 实际阅读来源为作者官网第四版，作品级对应榜单 OL15943909W；榜单 2004 初版与第四版内容不同，不能标称两版相同。作品匹配依据 Open Library 搜索索引，未从作品元数据页核对所有版本。
- 官网前言、正文第 1–16 章、附录 A–C、各章延伸阅读与习题的网页文字和网页显示代码均已分段读；参考文献本身、书中省略的代码、在线附加专题与源代码仓库未逐项阅读，代码和习题未运行。数学图形不会完整出现在网页文本中，不能把文字阅读误称图文公式通读。
- 书中各章所列编号图已视觉查看；图 9.46 疑似加载了与图 9.23 重复的资源，真实原图尚不能确认。附录 A、B 已查看所列图，附录 C 图片清单尚未完整核对。编号式第 1–14 章及第 16 章已看，第 15 章未发现编号式；附录 A 部分公式锚点已看，附录 B、C 的公式及全书大量无编号公式、习题公式仍未逐一视觉核验。视觉查看不等于独立验证推导或执行实现。
- 记录中的可疑原文、源码或图示与所有适用前提仍需后续验证，不能以推测纠正代替权威来源；读者导读应避开未核公式细节。
- 作者许可说明第四版文字 CC BY-NC-ND 4.0，图像 CC BY-NC-SA 4.0。公开可读不等于允许商业用途或改编发布，具体独立总结使用是否可行须依实际用途判断并在必要时取得许可；草稿只供内部审阅，未更新索引或发布。原书未下载，临时截图均已删除。

### 2026-12-18 折叠代码与附录 C 图示补核
- 附录 C 目录首页、C.1–C.4、Further Reading 与 Exercises 共 7 页，逐页检查图片、figure、canvas、SVG 元素：未发现附录 C 书中插图，img 仅网站标志；两个 SVG 分别是 C.2 的 O(n) 和习题的 z 数学符号。该结论针对当前官网页面，不宣称源代码仓库或其他版本没有图。
- 补读 C.1 的 4 个折叠片段：ParserTarget 声明各解析回调与延后错误，ParsedParameter 保存类型、名称、位置及不同值数组和查用标记。C.2 的 27 个折叠片段：GraphicsState 保存介质、材质、方向和两端变换；场景默认值包括 perspective、zsobol、gaussian、volpath、bvh 与 rgb；参数检索按名称和类型匹配、检查值数量并标记已读取；WorldBegin 重置状态并传入场景配置，重复介质名报错。片段有重复和嵌套，均按当前页面出现项阅读。
- 补读 C.3 的 13 个折叠片段：BasicScene 用锁和异步任务创建/获取相机、采样器、介质、纹理与光源；过滤器和胶片先建立，相机快门时间必须有效；介质给出动画变换时仅采用起始变换并警告。C.4、延伸阅读和习题页未发现折叠代码。上述只核页面中折叠块，未执行代码，不包含书中省略的源码实现。
- 图 9.46 疑点解除：本次重载作者网页的 `pha09f46.png` 成功，图像 1212×536，完整画面是三条纵向散射曲线，图例 θo = −1、−1.3、−1.4，图注设粗糙度方差 v = 0.02，与图注类型一致；不再将其视为与 9.23 重复。只目视图，不等于独立证明公式推导。临时截图已清理。
- 第 1.3 节系统总览补读网页 61 个折叠片段（含嵌套和重复）：命令行参数决定 GPU/wavefront 或 CPU 渲染；积分器预处理光源并分辨无限光源；分块渲染按波次并行、线程分别持有 sampler 和 scratch buffer，每个样本后重置 scratch buffer。相机采样波长和射线、按采样数缩放差分、遇 NaN 或无穷亮度记录错误并置黑；随机游走无相交时累加环境光，有交点时加发射、达到深度上限就返回，均匀球面选方向并以 1/(4π) 加权递归。页面片段已读不代表运行、证明或阅读仓库中省略的代码；其余章节折叠片段仍未系统补读。
- 第 1.1 节 5 个折叠位置已读：一处示范全局变量初始化，另 4 处为空的命名占位；1.2 和 1.5 无该类折叠块。第 2.1、2.2 页未见折叠块；2.3 的 5 块处理空权重、权重求和、随机数重缩放及边界、顺序定位并计算 PMF/重映射；2.4 的 2 块先由边缘分布采 y，再根据 y 插值权重采 x。上述读取不代替执行或独立证明，且还未盘点所有章节页面。
- 章节 3 折叠代码已盘点：3.1 无、3.2–3.11 依次为 4、2、1、1、4、4、20、16、3、15 处（含重复嵌套，按当前 DOM）。已实际读 3.2–3.6 共 12 处：Tuple2/3 算术与调试检查、向量/点/法线的显式转换，点减点得到向量；Ray 包含起点、方向、时间和介质，RayDifferential 保存并缩放相邻射线差分。3.7–3.11 共 58 处尚待读，尚不能声称第 3 章折叠代码读完。
- 第 3.7–3.11 的 58 个折叠位置已全部补读（含重复嵌套）：包围盒的空/退化判断与面积、体积、插值，八面体向量编码和方向锥，变换矩阵及其逆、相机观察矩阵、误差界，射线起点偏移与坐标框架，以及交互点的法线、介质、材质与着色几何。已见变换点带误差处理代码，但作者对投影变换 w≠1 的既有缺陷说明仍有效；未执行或独立验证代码。至此第 3 章 3.1–3.11 网页所列 70 个折叠位置已读取；第 4 章及之后仍待逐节盘点。
- 第 4.1–4.6 网页折叠位置依次为 0、0、0、1、23、29，已全部补读（含重复嵌套）：黑体公式将纳米转米；稠密光谱按波长索引、分段线性光谱区间外返回零并在节点间插值，黑体光谱按峰值归一；一组波长及其密度随路径传递，终止次波长时调整首项概率；XYZ 色匹配曲线采样后按密度加权，RGB 与 XYZ 按色域和白点转换，RGB 到有界反照光谱通过查表及三线性插值构造。未运行代码或把匹配色彩说成光谱唯一。

### 折叠代码补核：第 5 章（2026-12-18）
已通过第四版作者网站实际展开并阅读 5.1–5.4 的折叠代码，页面折叠链接分别为 19、53、10、48 个（嵌套引用和重复片段计入链接数）。相机代码覆盖射线与微分、环境相机、正交及透视投影、真实镜头与光圈采样；5.2 中两处图像平面面积片段为空，书中部分相机函数也未给出实现，不能视为完整源码已提供。5.3 中 `sample.pfilm` 的大小写差异仍按此前记录保留。5.4 的传感器采样使用光谱采样概率加权，以 24 色样的最小二乘拟合从传感器 RGB 到 XYZ；RGBFilm 按滤波权重累加并归一化，再加 splat，转换到输出色彩空间，GBufferFilm 额外保存几何及反照率等信息。代码仅阅读，未编译或运行。

当前补核范围为第 1–5 章及附录 C；其余章节折叠代码仍未逐项补核，不能据此宣称全书代码核完，也不能解除尚存的其他图、公式及版本限制。
- 第 1.4 节《How to Proceed through This Book》已补查，该页无 `a.codecarat.collapsed` 类型折叠代码；此前第 1 章列举遗漏此节，现补正。
- 第 6.1 节补读 13 个折叠位置（含重复）：Shape 统一边界、求交、面积和采样接口；包围盒相交逐坐标收缩射线区间，并以浮点误差界扩大远端；采样上下文保存交点、法线和时间。6.2–6.8 及其他章节尚待逐项补核。
- 第 6.2 节已盘点 107 个折叠位置，实际读取 DOM 索引 0–9（从零计数；0 的长片段分段读完），其余位置未逐项读。球面求交在物体空间用区间系数求二次根，按 z 和方位角裁切，再生成表面交互；球外按球所张圆锥采样、球内按面积采样并转换立体角密度，小角度使用近似以减轻数值误差。未运行或证明实现。
- 第 6.2 节继续补读 DOM 索引 10–44，涵盖交点裁切及参数坐标、表面切向量与法线微分、球内与球外采样和对应概率；索引 45–106 尚未逐项核对，后续继续。
- 第 6.2 节索引 45–106 也已补读，主要是前述求交、几何微分和采样片段的嵌套及重复；因此该页 107 个折叠位置已读。代码未运行，其适用变换与边界情况没有独立验证。第 6.3 节及之后仍待补核。
- 第 6.3 节全部 68 个折叠位置已补读（含重复嵌套）：圆柱侧面在物体空间求二次交点、按高度及方位角裁切；构造切线和法线微分，按面积采样并将 PDF 转成立体角测度。未执行代码，第 6.4 节以后待核。
- 第 6.4 节 30 个折叠位置已读：圆盘求交先检查平面，再按内外半径及角度裁切；采样代码使用同心圆盘采样、按面积给 PDF。疑点：给出的采样实现似未按内半径及最大方位角裁剪采样点，虽面积计算使用这两个量；该疑点尚未结合作者说明及源码验证，不能断言适用于环形或扇形，不宜照搬。代码未运行。
- 第 6.5 节盘点 183 处折叠位置（含重复和嵌套），目前实际阅读索引 0–11：三角网格共享顶点、法线、UV 及面索引，缓冲区缓存按内容查重并用锁处理并发插入；索引 12–182 尚未逐项补核。
- 第 6.5 节索引 12–17、19 续读；索引 18 很长，目前显示结果被截断，尚不能算完整读过，索引 20–182 也待核。
- 第 6.5 节索引 18 长片段已补读余下部分：三角形在面积或球面三角形上采样，数值不稳定时回退面积采样，可用着色法线对样本域做双线性变形并调整 PDF。索引 20 以后仍待核。
- 第 6.5 节索引 20–28 续读：重心坐标插值交点和 UV；遇退化 UV 或微分时构造替代坐标系，着色法线和切线从顶点插值。接续位置索引 29。
- 第 6.5 节索引 29–35 续读，系表面法线、着色切线及退化 UV 情况下法线导数的重复展开；下次从索引 36 接续。
- 第 6.5 节索引 36–51 续读，复核了面积采样、球面采样与余弦权重变换的折叠片段；接续索引 52。
- 第 6.5 节索引 52–63 续读，包括采样 PDF 回退与球面采样逆映射；接续索引 64。
- 第 6.5 节索引 64–81 续读：射线求交将顶点平移、轴置换与剪切，使射线便于计算边函数；边函数为零时可用双精度重算，并用误差界剔除过近交点。接续索引 82；不视作代码运行或推导证明。
- 第 6.5 节索引 82–93 已读，主要重复展开射线变换和表面微分；接续索引 94。
- 第 6.5 节索引 94–102 已读，重复展开表面误差界、法线和着色几何；接续索引 103。
- 第 6.5 节索引 103–116 已读，重复展开着色几何；接续索引 117。
- 第 6.5 节索引 117–128 已读，仍为着色几何和采样细节的重复展开；接续索引 129。
- 第 6.5 节索引 129–182 已补读，涵盖球面三角形采样及其逆变换，退化情形返回保守结果；至此 183 个折叠位置均读过（含重复）。代码未运行或独立证明。第 6.6 节及其后仍未系统补核。
- 第 6.6 节盘点 158 处折叠位置，实际读了索引 0–4：双线性面片以四顶点插值位置和偏导，考虑纹理参数、法线和误差界；后续从索引 5 补读。代码未执行，公式未独立证明。
- 第 6.6 节索引 5–11 续读，涉及纹理坐标下表面与法线偏导的计算，未独立证明；接续索引 12。
- 第 6.6 节索引 12–22 续读：面片交点与着色法线、误差界及矩形判断；接续索引 23。
- 第 6.6 节索引 23–37 核读：矩形用几何检验及精确面积，一般面片用 3×3 网格近似面积；重复代码以去除空白后的完整内容比对去重。接续索引 38。
- 第 6.6 节索引 38–52 已核：角点法线方向锥，射线面片求交解二次式并以参数范围、距离和误差界筛选；重复片段按规范化空白后内容去重。接续索引 53。
- 第 6.6 节索引 53–99 已核；其中 53–88 均与先前片段按空白规范化后完全相同，89–99 涵盖图像分布或近似面积分布抽样、参数密度通过叉积转换至面积密度。接续索引 100。
- 第 6.6 节索引 100–129 已核：面积 PDF 反求、矩形的球面矩形采样与余弦权重；非矩形、有图像分布或视角过小时回退面积采样。接续索引 130。
- 第 6.6 节索引 130–157 已核，补充立体角 PDF 及球面矩形采样逆变换；158 处折叠位置均已阅读或与已读片段在空白规范化后完全一致。未执行实现，也未独立证明其数学。后续从 6.7 开始。
- 第 6.7 节盘点 66 个折叠位置，已读索引 0–15：曲线用 Bézier 控制点和宽度确定包围盒，按近似曲率选择递归深度，分割后用包围盒裁剪，再检查末级距离和宽度；带状、平面和圆柱视觉形式处理法线不同。接续索引 16。代码未运行。
- 第 6.7 节索引 16–29 已读，多为前述末级求交和交点几何展开；接续索引 30。
- 第 6.7 节索引 30–65 已核，其中 31–65 为空白规范化后与已读片段完全一致；该节 66 处折叠位置完成阅读或去重核对。接续 6.8。
- 第 6.8 节 14 处折叠代码已读：下一个浮点数、变换误差界、沿法线偏移射线起点与舍入，以及三角形交点误差界。原书对投影变换 w≠1 的既有缺陷说明仍适用；未执行或独立推导。至此第 6.1–6.8 网页折叠代码均读或完成内容去重核对；第 7 章以后尚未完成。
- 第 7.1 节 19 个折叠位置已读：几何图元关联形状、材质、面光源和介质；alpha 检查可随机忽略交点继续追踪；变换图元在局部空间求交后再变换交互点，动画边界使用运动边界。代码未运行。接续 7.2。
- 第 7.2 节页面无该类折叠代码；第 7.3 节盘点 148 处，尚未逐项补读。
- 第 7.3 节 148 个折叠位置中已读索引 0–7，内容包括 SAH、HLBVH、中点及等数拆分选项，图元边界初始化、分配器、并行构建和线性化存储；接续索引 8。未运行代码。
- 第 7.3 节索引 8–17 已读或与前述完全重复；18–27 的工具输出截断，不能计为已读，需从 18 重读并拆分长片段。
- 第 7.3 节索引 19 的长片段已分段重读：SAH 在 12 个桶间比较分裂代价与叶子代价；图元过多时并行递归构建。索引 18 与 20 起仍按待核处理。
- 第 7.3 节索引 18、20–22 已补读；索引 23 起仍待核。
- 第 7.3 节索引 23 已分段读；24–59 在空白规范化后均完整包含在已读的 0–23 内容中，因此按重复嵌套核对，不重复计作独立实现；接续索引 60。
- 第 7.3 节索引 60–89 同样完整包含于前面已读内容（空白规范化比对）；接续索引 90。
- 第 7.3 节索引 90–119 已核：HLBVH 对质心求 Morton 编码、基数排序、依据前缀分组并行建立树丛，上层用 SAH 汇合；部分位置为此前已读内容的完整子串。接续索引 120。
- 第 7.3 节索引 120–147 已核：LBVH 按 Morton 位递归生成节点，线性化时保存第二子节点偏移；遍历使用栈优先近节点，找到交点后缩小 tMax。至此该节 148 个折叠位置均已阅读或与已读内容通过规范化完整包含比对；未运行程序。第 7 章折叠代码补核完成，第 8 章以后及附录 A/B 仍待核。
- 第 8.1–8.2 页无该类折叠代码；8.3 的 2 处、8.4 的 2 处及 8.5 的 6 处已读：统一 sampler 接口；独立采样器按像素和种子定位随机数序列；分层采样按维度置换层次，层内可抖动或取中心。代码未执行，接续 8.6。
- 第 8.6 节 16 处折叠代码已读：基数反转、按位置换及 Owen 扰动，前两个维度通过模逆与像素坐标定位 Halton 索引；其余维度按不同素数采样。代码未运行或证明。接续 8.7。
- 第 8.7 节盘点 48 处折叠代码，已读 0–11：Sobol 矩阵异或生成样本、Owen 与快速扰动，以及像素前两个维度重映射；索引 12–47 待续，代码未执行。
- 第 8.7 节索引 12–47 已读或通过空白规范化后与已读内容完整包含比对；Padded Sobol 依像素和维度置换样本序号，ZSobol 将 Morton 序号的四进制数字置换后再生成样本。该节 48 处均已核，代码未执行；接续 8.8。
- 第 8.8 节 15 个折叠位置已读：滤波器统一接口，Box、Triangle、截断高斯、Mitchell 和窗化 sinc；一般滤波器离散化近似分布抽样，按采样密度权重修正。第 8 章网页折叠代码已核，代码未执行，公式及此前记录的源文疑点仍不能宣称完全验证。
- 第 9.1 节 9 处折叠代码已读：BxDF/BSDF 接口、反射与透射标志、采样概率及局部着色坐标变换，反射率用带概率密度的样本估计。未运行代码；接续 9.2。
- 第 9.2 节 3 处、9.3 节 8 处折叠代码已读：理想漫反射为 R/π、余弦半球采样；折射按方向处理折射率比并检查全反射，介质和导体 Fresnel 的参数类型不同。既有源文方向/临界角疑点未因读代码而解除。接续 9.4。
- 第 9.4 节 20 个折叠位置已读或通过完整包含比对：理想导体采镜面方向，粗糙导体采微表面法线，Fresnel 用复折射率，采样密度随变量变换。接续 9.5，未运行代码。
- 第 9.5 节 46 个折叠位置已读或完成完整子串去重：按 Fresnel 权重选择反射或透射；介质间 radiance 模式折射项需折射率平方修正，粗糙界面和薄介质分别处理，薄介质累加界面间多次反射。未运行代码或独立证明，接续 9.6。
- 第 9.6 节 17 处折叠代码已读或完成重复内容比对：Trowbridge–Reitz 分布、遮蔽项、可见法线采样和粗糙度参数；末尾重现导体采样部分。未执行、未独立证明。接续 9.7。
- 第 9.7 节 27 处折叠位置已读或核对重复：广义半向量用于粗糙介质的反射与折射，按 Fresnel 分支和相应 Jacobian 计算概率；radiance 折射还需折射率平方因子。代码未运行，接续 9.8。
- 第 9.8 节 10 处折叠位置已读：测量反射数据按入射方向、微表面法线与波长查询，用可见法线分布的反变换和插值评估光谱；代码未执行，接续 9.9。
- 第 9.9 节 57 处折叠位置已读或核对重复：毛发模型按内部散射次数汇总衰减，使用吸收光谱计算单程透射，考虑鳞片倾斜与纵向/方位分布，并按各阶权重采样。至此第 9 章折叠代码已核；未运行代码或证明相关公式，记录的源文疑点仍需处理。
- 继续补核第 10.1 节 34 处折叠代码，已读或按空白规范化内容完整包含核对：辅助射线与切平面交点估计屏幕微分，最小二乘求纹理坐标微分，镜面反射与折射传播差分并丢弃异常大值。未运行代码；后续从 10.2 开始。
- 第 10.2 节 22 处折叠代码已读或完成完整包含核对：UV、球面、柱面、平面及三维点映射都产生纹理坐标和微分。源页球面映射疑点：返回 st 顺序是 θ/π、φ/(2π)，但 dsdp 看似 φ 导数、dtdp 看似 θ 导数，可能顺序不一致；尚未核对权威勘误或独立验证，不把它当确定错误。代码未运行，接续 10.3。
- 第 10.3 节 8 处折叠代码已读：标量与光谱纹理接口，缩放、按权重或方向混合纹理并在零权重时跳过计算。未运行，接续 10.4。
- 第 10.4 节 35 处折叠代码已读或完成重复内容核对：图像与 MIPMap 按文件和滤波选项缓存，点、双线性、三线性及 EWA 滤波按纹理微分选择层级；EWA 限制各向异性并对椭圆内像素加权。查表数字已查看，但未独立验证表值或运行实现。接续 10.5。
- 第 10.5 节 42 处折叠代码已读或核对重复：材质取纹理构造 BxDF；光谱折射率随波长变化时终止次波长；混合材质根据纹理与哈希选取；法线贴图或位移微分更新着色几何。全第 10 章网页折叠代码已核，未运行，也不解除 10.2 球面映射疑点；继续第 11 章。
- 第 11.1–11.2 页面未见该类折叠代码；11.3 的 5 处已读，Henyey–Greenstein 相函数用 g 控制方向分布，采样返回相同相函数值和 PDF，接近各向同性时单独处理。未运行或证明，接续 11.4。
- 第 11.4 节 63 处折叠代码已读或完成重复内容核对：均匀介质返回单段消光上界；网格介质使用 DDA 遍历体素并逐段返回上界，按密度或 RGB 网格查吸收、散射和发射。第 11 章网页折叠代码已核，未执行代码，不代表全部无编号推导已证明；接续第 12 章。
- 第 12.1 节 10 个折叠位置已读：光源按类型采样入射光、发射光、概率和功率，采样上下文带位置与法线，稠密光谱使用共享缓存。未运行，接续 12.2。
- 第 12.2 节 23 处折叠代码已读或完成重复比对：点光源按距离平方衰减，聚光灯依方向衰减，投影光源将方向映射至图像，测角光源用球面映射查方向强度；其中两个“构建投影采样分布”占位块为空，不能当作已提供实现。未运行。接续 12.3。
- 第 12.3 节 2 处、第 12.4 节 11 处折叠代码已读：远光源用场景包围球定义远端可见性；面光源采样形状并考虑单/双面、透明遮罩和纹理发射。未运行代码，接续 12.5。
- 第 12.5 节 36 个折叠位置已读或重复核对：均匀环境光球面均匀采样；图像环境光在等面积球方映射下按图像分布采样，允许不完整 PDF 时可用补偿分布；门户环境光把可见矩形范围映射到环境图并按 Jacobian 换算密度。未独立推导 Jacobian 或运行代码。接续 12.6。
- 第 12.6 节共盘点 103 处折叠位置，已读索引 0–15：均匀光源选择、按光功率的别名表和依位置及方向估计光源界的重要性。疑点：源代码中 d2 初始化为距离平方，随后下限采用包围盒对角线长度的一半，量纲看似不一致；尚未查勘误或独立验证，不断言错误。索引 16 起未核。
- 第 12.6 节索引 16–53 已读或通过完整包含比对：面光源强度界、量化边界及 BVH 中按重要性递归选择光源，选择概率沿路径相乘；接续索引 54。源码量纲疑点仍保留，未运行。
- 第 12.6 节索引 54–102 已读或通过完整包含比对：有限光源按方向范围与功率等估计构建光源 BVH，无限光源另存，采样按子节点重要性更新概率。至此第 12 章折叠代码完成，12.2 的空占位与 12.6 的量纲疑点仍保留；未运行，继续第 13 章。
- 第 13.1–13.2 网页未见该类折叠代码；13.3 的 43 处已读或按完整包含去重核对：简单路径追踪循环累积发射，按选项采样光源与 BSDF，跳过无材质介质边界并更新 throughput，区分镜面反弹避免重复计光。未运行代码，接续 13.4。
- 第 13.4 节共 63 处，已读索引 0–7：改进路径追踪对直接照明与发射用 MIS，透射时保存折射率比例供俄罗斯轮盘判断。源页面光源命中 MIS 权重代码使用 `bsdfPDF`，但本节路径状态声明及更新使用 `p_b`；疑似名称不一致，需对照权威源码或勘误，暂不断言。接续索引 8。
- 第 13.4 节索引 8–62 已读或与已读代码完整包含比对，直接光采样含光源选择概率、遮挡检查及非 delta 光源的 MIS。至此第 13 章折叠代码核完；前述 `bsdfPDF` 命名疑点仍待权威核对，未运行。接续第 14 章。
- 第 14.1 节 29 个折叠位置已读或核对完整重复：沿各介质上界分段指数采样，累积上界透射率并调用回调，特殊处理首波长上界为零和无限长度。未运行，14.7/14.8 源式疑点不因读代码解除；接续 14.2。
- 第 14.2 节盘点 278 处，索引 0–56 已读或按空白规范化后完整包含核对：简单体积积分器仅留首个波长、以吸收/真实散射/空碰撞概率做 delta tracking，并明确不支持表面散射；随后声明完整体积积分器。接续索引 57，未运行代码。
- 第 14.2 节索引 57–59 已分段读：完整体积积分器对真实/空散射更新光谱路径权重，组合直接照明与相函数采样；还处理表面反射、BSSRDF 探测段与俄罗斯轮盘。权重推导未独立证明，代码未执行。接续索引 60。
- 第 14.2 节索引 60–189 均为空白规范化后已读完整父片段的子串，已去重核对；接续索引 190。
- 第 14.2 节索引 190–277 已读或按完整包含去重：阴影路径穿越介质时用 ratio tracking 估计透射，分别累计采样权重并对不同策略组合。源页 `SampleLd` 声明末参数为 `inv_w_u`、正文却使用 `r_p`，疑似名称不一致；仍需核对原书或勘误。该节 278 位置已核代码文本，不代表执行或证明，接续 14.3。
- 第 14.3 节 187 处折叠代码已分段读或按完整包含去重：分层 BxDF 模拟界面间随机游走、介质散射与透射，结合虚拟光源 MIS 和概率估计；包含非散射介质、镜面界面与双面处理条件。未运行或独立证明公式。至此第 14 章折叠代码补核完，14.7、14.8 及 14.2 名称疑点仍待权威核对；继续第 15 章。
- 第 15.1 网页未见该类折叠代码；15.2 的 10 处已读：GPU 适用的结构数组、原子计数工作队列及按类型分队列，分别支持 GPU 与 CPU 并行循环。代码未执行，接续 15.3。
- 第 15.3 节盘点 207 处折叠位置，索引 0–29 已读或核对重复：按扫描线分批生成相机射线，逐深度重置队列并分派求交、介质、材质、阴影和次表面计算，最终更新胶片。接续索引 30，代码未运行。
- 第 15.3 节索引 30–69 已读或核对重复：每条路径按深度分配直接、间接与介质随机维度；求交结果分发到不同工作队列，逸出射线按 MIS 累计环境光。接续索引 70。
- 第 15.3 节索引 70–91 已读或核对包含关系：命中面光源使用光源/路径权重，材质队列区分可处理纹理，构造 BxDF 后分发间接射线与阴影射线。源页阴影起点偏移的第二条件为 `IsTransmissive && IsReflective`，与 13.4 的“透射且非反射”分支不同，可能是笔误或实现差异，需权威复核；代码未执行。接续索引 92。
- 第 15.3 节索引 92–167 均为空白规范化后已读父片段的完整子串，已去重核对；接续索引 168。
- 第 15.3 节索引 168–206 已读或完整包含去重，最终阴影求交和按相机权重、滤波权重写胶片；该节 207 处及第 15 章网页折叠代码已核。未执行 GPU 或 CPU 代码，阴影起点条件疑点仍待核；继续第 16 章。
- 第 16.1–16.5 网页逐页检查，未发现 `a.codecarat.collapsed` 代码位置；这不代表没有无编号公式、正文图示缺口或可运行代码。第 16.2 图 16.2 另有三幅图下缘此前未完全加载，仍待补看。
- 附录 A.1 的 17 个折叠位置已读或核对重复：别名表将权重归一化，配对过低/过高桶，采样时返回选中结果的 PMF 和重映射随机数。未运行，接续 A.2。
- 附录 A.2 的 6 处折叠代码已读，按累计权重更新蓄水池样本；A.3 页面无该类折叠代码；A.4 的 20 处已读或完整包含去重，分段常数分布先取绝对值、构造 CDF 并可采样及反查。未运行，A.5 待续。
- 附录 A.5 的 46 处折叠代码已读或核对重复：二维分布先采边缘再采条件分布，积分图用于任意窗口的累计积分与二分反演，圆盘同心映射保留中心特例。附录 A 所列 A.1–A.5 网页折叠代码已核；未运行或证明公式。接续附录 B。
- 附录 B.1 页面无该类折叠代码；B.2 的 25 处已读：快速指数近似、补偿求和、稳定二次求根、区间夹逼求根、在线方差、矩阵、随机数与带舍入界的区间算术。未运行或独立证明，接续 B.3。
- 附录 B.3 的 3 处折叠代码已读，进度报告器保存原子进度、线程和可选 GPU 事件；B.4 的 16 处已读或去重，覆盖二维数组、带标签指针、体素网格插值及临时缓冲区。未运行；接续 B.5。
- 附录 B.5 的 63 处折叠代码已读或核对重复：图像通道编码/线性化、边界模式、双线性插值、窗化 sinc 放大、逐层降采样生成图像金字塔及颜色编码接口。未运行或验证数值；接续 B.6。
- 附录 B.6 的 30 处折叠代码已读：浮点原子加法、线程池作业、分块并行循环、异步结果与线程局部存储；仅阅读未执行。接续 B.7。
- 附录 B.7 页面未见该类折叠代码；附录 B.1–B.7 所列节网页折叠代码已读或去重核对，未运行。主文章节标题页、附录标题页及各章延伸阅读/习题页的折叠位置尚未统一盘点，书中省略代码与源码仓库不在本次范围，不能称全书所有代码无遗漏。
- 本轮逐页盘点第 10–16 章标题页和目录所列延伸阅读、习题页，以及附录 A/B 标题页、延伸阅读和习题页，均未发现 `a.codecarat.collapsed`；第 16 章目录无习题页。第 1–9 章类似标题/延伸阅读/习题页仍未统一盘点，不能宣布全站所有折叠位置均完成；目录代码段不含书中省略的仓库实现。
- 2026-12-18 再逐页盘点第 1–9 章各标题、Further Reading、Exercises 共 27 页，均未发现 `a.codecarat.collapsed` 位置；此前“未统一盘点”缺口解除。结论仅覆盖当前作者网站该类折叠链接，不包括未展示的仓库源码。公式、习题推导仍非全部独立视觉核对。

- 2026-12-18 在作者网站第 16.3 节 Emerging Topics 再次逐幅查看图 16.2 的 b、c、d 图下缘，均已加载并看至图片底部：b 是表面反照率特征图，c 是表面法线特征图，d 是去噪后的书架场景；d 图需等待较久后才显示。图注明确使用 NVIDIA OptiX 7.3 去噪器。此前本记录“第 16.2 图 16.2 三幅下缘仍待补看”以本条为准：图位于第 16.3 节，三幅下缘本次已补看。此项不扩大公式或习题的独立核验范围。

### 2026-12-18 无编号正文公式补读（进行中）
- 第 1.1 节 Literate Programming 页面未发现数学 SVG。第 1.2 节 Photorealistic Rendering and the Ray-Tracing Algorithm：已结合正文视觉读取四个无编号独立公式：射线 r(t)=o+td，t 的合法范围为 [0,∞)；原点为中心的球面方程及射线代入后的二次方程，最小正根对应首次交点；各向同性点光源的微分照度与功率、入射余弦成正比，与距离平方成反比。第五个独立式为已核过的编号式 1.1。当前仅完成该节独立显示公式，行内公式部分可访问标题缺失下标，尚未逐项视觉核对；第 1.3 节起无编号公式待继续。未独立推导或运行代码。
- 第 1.3 节独立显示公式仅编号 1.2，已重新视觉读取及结合上下文：均匀球面随机方向的密度为 1/(4π)，单样本估计需按密度加权，期望正确不代表单次无误；带最大深度的实现不等于完整无限路径解无偏。第 1.4 节没有数学 SVG；第 1.5、1.6 节未见独立显示公式，行内符号仍未逐一视觉核对。整个第 1 章行内符号及后续章节待继续，不标全章数学完成。
- 第 1.5 节全部 9 个行内数学 SVG 集中在命名约定段，现已视觉读取：p 对应位置、w 对应方向 ω，末尾 p 表示撇号、下划线表示下标（也有 wi、Li 等省略下划线的短名），Sample_f 的下划线用于避免把函数 f 误读成大写 F。第 1.6 节两项可访问标题为 O(n²) 与 256×256，尚未视觉核看对应上下文。
- 第 1.6 节两个行内数学表达已视觉读取：作者用 O(n²) 描述早期辐射度方法的计算难度，并将 256×256 用于 Kajiya 当年双球路径追踪实例；这属于书中历史叙述而非现代性能基准。
- 第 1.2 节补看散射及渲染方程处行内符号：BRDF 为 f_r(p,ω_o,ω_i)，ω 为单位方向；出射辐亮度 L_o 为自发光 L_e 与全方向入射辐亮度经 BSDF 和余弦加权积分之和。1.3 节相机采样段补看 λ 及 [0,1) 等行内符号；其余行内符号仍待逐项覆盖。
- 第 1.2 节再核点光源的 Φ/(4π)、常见情况下的 O(m log n)（m 为像素数、n 为物体数）及介质透射率 T_r 上下文；有介质时真空传播假设失效，介质也可沿射线增加辐射。1.3 节补看球面方向抽样 ω′ 和两个 [0,1) 随机值；这些是按具体画面补读，不主张全节行内式无遗漏。
- 继续第 1.3 节补看行内数学：L_i 是射线起点的入射光谱辐亮度；相机差分使用图像平面 x、y 方向相邻像素的射线估计纹理变化；随机方向用于递归估计入射辐亮度。此补读不宣称 1.2–1.3 全部行内符号已逐一覆盖。
- 第 2.1 节无编号独立式（按网页 .displaymath 顺序从 0 计数，本批视觉读取 9、12–15、17、22–27）：均匀区间上余弦期望为零；均匀 PDF 估计量期望展开为原积分；三维长方体均匀密度为体积倒数、估计量按体积缩放；一般 PDF 的估计期望按分母和密度消去，要求被积函数非零之处密度非零；效率为方差与计算时间乘积的倒数；偏差定义、均匀样本均值与半个最大值的对比，后者有偏但一致，书述方差阶分别为 O(n⁻¹)、O(n⁻²)；MSE 为估计误差平方的期望。未独立推导。其余独立式或行内数学未在本批全部视觉核验，后续继续该节。
- 第 2.1 节继续视觉查看未编号独立式索引 0、3、5–7、19、29：独立变量的联合分布相乘；以光源功率占比选择光源；连续情形 PDF 与 CDF 的导数、区间概率的积分以及标准均匀 PDF；方差在常数缩放下乘以常数平方；用高精度参考估计 MSE。结合此前已看的编号式，当前页面 30 个独立显示公式均已有视觉阅读记录；不表示每个行内数学符号、习题、独立推导已完成。
- 第 2.2 节独立显示公式从零编号 0–5 已视觉补读：分层区域不重叠并覆盖积分域；各层估计量、该层均值和方差，以及层间独立时总体方差的展开；文中进一步假设样本数与层体积成比例，得到简化方差。此前比较编号式 2.12 已看；不将该条件下结论泛化为任意分配必然降低方差。第 2.2 节剩余独立式及全部行内表达尚待继续。
- 第 2.2 节独立式索引 8–11 已结合正文视觉阅读：理想重要性密度与非负被积函数成比例时，归一化常数依赖待求积分，估计项变成常数；窄高斯例用三段密度对比匹配和不匹配采样。源页存在两处值得保留的内部不一致：公式高斯峰在 1/2，旁文却称 1/4 及 0.2–0.3；第二个分段 PDF 的中间密度写 0.2，后文却说该区域 0.4。需对照作者勘误，不据此自行改写。
- 第 2.2 节继续视觉补读独立式索引 12、14、16、19–22、25：乘积被积函数若只按一个因子采样，另一个因子的变化仍可导致高方差；多重重要性采样的多分布求和及两分布 balance 形式；MIS compensation 从单一密度减去阈值并截断、归一化，但各采样技术合起来仍须覆盖非零被积区域；俄罗斯轮盘按终止概率使用常数或按存活概率修正并保持期望，可能增加方差但节省计算；分裂在每个 X 下复用计算并采多个 Y。未逐项独立证明，所有行内表达尚未核完。
- 第 2.3 节现已逐项视觉查看页面 7 个独立显示式：离散 CDF 的累积概率与反查、未归一权重等价条件；线性密度归一化、CDF 和逆函数，以及 a=b 时原逆式不定而改写式较稳定。编号式 2.19–2.20 已在前次阅读；行内符号未逐个盘点，代码未运行。
- 第 2.4 节 20 个独立显示式已在本轮或先前编号式核对中视觉读取：单变量 CDF、密度变换及 sin 示例；多维 Jacobian 和极坐标例；独立联合、边缘与条件密度；双线性密度先采 y 再条件采 x。源页在变换推导开始处将 Pr{Y≤f(x)}=Pr{X≤x} 紧接着一一对应且导数可正或负陈述，这一等式只按递增情况成立，递减时不应沿用；作者随后注明正导数假设并用绝对值给出一般密度式。此前记录的一一映射并不保证导数处处严格非零的限制仍保留。行内符号及独立推导不在本次完成范围。
- 第 3.1 节两个无编号独立显示式已视觉阅读：向量由线性无关基向量的唯一系数组合表示；点则还须加上参考原点，因而点与向量虽可都用坐标存储，数学角色不同。第 3.2 节未发现独立显示公式；两节行内数学仍未逐项核验。接续第 3.3 节。
- 第 3.3 节补读无编号独立式：三维点积按对应分量求和、交换与分配性质；叉积行列式仅为记忆法，并非混合向量和标量矩阵的严格构造；由单位向量构造两条正交基的表达式在 z 分量接近 -1 时会数值失稳，书中采用改写实现。该页 8 个独立显示式连同此前编号式均已视觉读取，行内表达未逐一清点，代码未运行。
- 第 3.4、3.5、3.7 节网页未发现独立显示式；第 3.6 节唯一独立式为已读编号 3.4，射线 r(t)=o+td 且 t 非负。以上各节的行内数学没有逐项清点；接续第 3.8 节。
- 第 3.8 节补读未编号显示式：单位方向的 cosθ 等于 z 分量；在 sinθ 非零时可由 x、y 除以 sinθ 得到 cosφ、sinφ；保面积方形到圆盘映射的首扇区 r=u、φ=(π/4)v/u 仅适用于页面指定扇区且中心需特殊处理。结合此前编号式 3.5–3.9，页面 8 个独立显示式已视觉阅读；行内数学未全面清点，未证明映射。
- 第 3.9 节独立显示式索引 0–4 已视觉补读：点与向量的变换记号；齐次点以非零 w 除前三分量恢复笛卡尔坐标；4×4 矩阵按零开始编号，列表示基向量和原点的变换。需区分同一坐标系内移动物体与跨坐标系表示；剩余显示式从索引 5 续读，行内式未全面核对。
- 第 3.9 节继续视觉阅读独立式索引 5–11：恒等矩阵、平移的复合和逆，点的齐次权重 1 带来平移而方向向量的权重 0 保持不变；缩放按轴乘因子，逆缩放取倒数并要求对应因子非零。接续索引 12，未运行代码。
- 第 3.9 节显示式索引 12–22 已视觉阅读：绕同一轴的旋转可合并，正交旋转矩阵的逆为转置；三轴旋转矩阵依本书左手坐标约定；任意轴旋转把向量拆成轴向和垂直分量，另一个垂直方向由叉积构造；Householder 两次反射可把一个单位方向转至另一个，展开式用 Kronecker delta 表示矩阵元素。结合前述 0–11，本节 23 个独立显示式已视觉阅读；不等于代码运行或独立证明。
- 第 3.10 节 4 个独立显示公式与第 3.11 节唯一独立式已视觉补读：法线经逆转置保持与变换后的切线正交，复合变换的逆顺序相反，正交归一局部坐标框架可用转置代替逆；改变坐标系手性时，由变换后切线叉积形成的法线方向需相应调整。第 3 章各节独立显示式现均已结合前次编号式记录视觉阅读，行内数学、习题及独立推导仍未全部核对。
- 第 4.1 节已开始视觉补读独立显示式索引 1–3：辐射通量是单位时间能量，恒定通量例以能量除时间，时间积分可反求能量；其余显示式暂未补读。旁文将光速写为 299,472,458 m/s，与标准真空光速 299,792,458 m/s 不一致，疑似笔误，待核权威勘误；不可照搬。当前暂停，接续 4.1 索引 0、4 起及所有未核行内式。
- 2026-12-21 继续使用 Ego Lite 查阅作者官网 [4.1 Radiometry](https://www.pbr-book.org/4ed/Radiometry,_Spectra,_and_Color/Radiometry.html)，视觉补读本页 20 个独立显示式（按 DOM 顺序零起计索引 0–19，包括此前已读 1–3）：光子能量与波长关系；点光源在同心球上照度随距离平方衰减；照度、通量与方向强度的微分和积分关系；倾斜照射的余弦因子；辐亮度对投影面积及立体角的定义；表面两侧极限和入射、出射方向约定；光谱辐亮度的波长积分，以及用视觉效率函数加权。各公式的适用条件结合正文，不将均匀各向同性点源关系推广为任意光源。原网页光速数值疑似笔误仍待核勘误。图 4.1–4.4 依先前记录已看；行内数学和单位表格未在本轮逐项复核，未独立推导。
- 继续视觉阅读 [4.2 Working with Radiometric Integrals](https://www.pbr-book.org/4ed/Radiometry,_Spectra,_and_Color/Working_with_Radiometric_Integrals.html) 全部 7 个独立显示式（索引 0–6）：照度由入射辐亮度按余弦加权积分；投影立体角吸收余弦；球坐标立体角微元含 sin θ；半球积分展开；面积元转换为立体角涉及距离平方和发射面余弦，代入得到同时含接收面及发射面夹角的面积积分。按文中限定方向与几何条件理解，不当作无条件公式。此前图 4.5–4.9 已观察；本轮未逐项视觉复核行内数学或推导。下一断点为 4.3 的独立显示式及后续章节公式，尚不能把全书公式标为完成。


## 2026-12-21 五语复核及本地验证

依据既有官网全文、图表和代码阅读记录，补看独立公式和行内数学并记录例外范围；五语19单元逐字段复核、补充关键过程及条件，全书导读依据第四版作者序言译改并保留署名。五语各19单元通过本地 API 与哈希校验；未独立证明或运行代码。

- en: `ed9a515b4d8ecf8e221b33daa5a9f4b22003dd69aba5ea7dde651632bed59811`
- hi: `45322b999c45c4626da9d66e564d95b04638dfee755aec6d947394d2f70eb613`
- ja: `4d24f9d7b578948b16f5b4cfe3d1ffd7f95ec7db51ac5ada966f91304db80e12`
- ko: `68b8f24b0b8724e1771bfe01d600e072305072fef880171feab2518a1f27f537`
- zh-Hans: `ef0d23e873ba8482526acf08220615b05b4593a03edd093ab330069626ee574b`
